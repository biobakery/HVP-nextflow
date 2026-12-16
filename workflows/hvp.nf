#!/usr/bin/env nextflow
nextflow.enable.dsl=2

// ═════════════════════════════════════════════════════════════════════════════
// HVP orchestrator
//
// Three stages, in order. Each stage reads one kind of data and produces the next
// (conf/components.json names them), and runs whichever of its components were
// selected. The orchestrator only wires; every tool runs inside a component.
//
//   1 preprocess            raw reads      → clean reads     chain
//   2 read_profiling        clean reads    → read profiles   parallel
//   3 assembly              clean reads    → contigs         parallel
//
// chain:    components run one after another; with none selected the stage
//           passes its input straight through.
// parallel: every selected component reads the same input; outputs are mixed.
//
// To add a component: register it in conf/components.json, write
// subworkflows/local/components/<name>/main.nf to its stage's contract, and add
// one `if (on('<name>'))` block in that stage below.
// ═════════════════════════════════════════════════════════════════════════════

include { merge_pairs          } from '../modules/local/merge_pairs/main.nf'
include { version_log          } from '../modules/local/version_log/main.nf'

// 1 · preprocess
include { KNEADDATA            } from '../subworkflows/local/components/kneaddata/main.nf'
// 2 · read_profiling
include { BAQLAVA              } from '../subworkflows/local/components/baqlava/main.nf'
// 3 · assembly
include { ASSEMBLY             } from '../subworkflows/local/components/assembly/main.nf'

workflow HVP {

    take:
    ch_reads    // Channel: [ [id: sample, paired_end: bool], reads ]
    components  // List<String>: resolved by resolveComponents(), in pipeline order

    main:
    def on = { String name -> name in components }

    // ── 1 · preprocess: raw reads → clean reads (chain) ─────────────────────
    // Two channels leave this stage: one read file per sample for the
    // profilers, and the separate mates of paired samples for the assemblers.
    if (on('kneaddata')) {
        KNEADDATA(ch_reads)
        ch_clean = KNEADDATA.out.reads
        ch_parts = KNEADDATA.out.parts
    } else {
        // No read QC: pairs are concatenated for the profilers (as KneadData
        // would have done), and the raw mates go to the assemblers.
        ch_parts = ch_reads.filter { meta, r -> meta.paired_end }.map { meta, r -> tuple(meta.id, r) }
        ch_clean = merge_pairs(ch_parts).merged
            .map { sample, f -> [ [id: sample, paired_end: true], f ] }
            .mix( ch_reads.filter { meta, r -> !meta.paired_end } )
    }

    // ── 2 · read_profiling: clean reads → read profiles (parallel) ──────────
    ch_profiles = Channel.empty()
    if (on('baqlava')) {
        BAQLAVA(ch_clean)
        ch_profiles = ch_profiles.mix(BAQLAVA.out.profiles)
    }

    // ── 3 · assembly: clean reads → contigs (parallel) ──────────────────────
    ch_contigs = Channel.empty()
    if (on('assembly')) {
        ASSEMBLY(ch_clean, ch_parts)
        ch_contigs = ch_contigs.mix(ASSEMBLY.out.contigs)
    }

    // ── Run record: tool versions, databases, components ────────────────────
    if (params.log_versions) {
        version_log(components.join(','))
    }

    emit:
    clean_reads   = ch_clean
    read_profiles = ch_profiles
    contigs       = ch_contigs
}
