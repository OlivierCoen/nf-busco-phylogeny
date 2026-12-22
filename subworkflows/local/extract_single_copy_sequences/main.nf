nextflow.enable.types = true

include { RENAME_SEQUENCES as RENAME_BUSCO_SEQUENCES   } from '../../../modules/local/rename_sequences'
include { GET_SINGLE_COPY_BUSCO_PROTEINS               } from '../../../modules/local/get_single_copy_busco_proteins'
include { CONCAT_SEQUENCES                             } from '../../../modules/local/concat_sequences'

/*
========================================================================================
    SUBWORKFLOW TO EXTRACT SINGLE COPY SEQUENCES FROM EACH FASTA FILE USING BUSCO RESULTS
========================================================================================
*/

record Input {
    id: String
    fasta: Path
}

record BuscoOutput {
    single_copy_proteins: Path
    full_table: Path
}

workflow EXTRACT_SINGLE_COPY_SEQUENCES {

    take:
    ch_main: Channel<Input>
    ch_busco_out: Channel<BuscoOutput>
    min_presence_threshold

    main:

    // -----------------------------------------------
    // REPLACING THE HEADER OF EACH BUSCO SEQUENCE BY THE SEQUENCE OF THE ORGANISM
    // -----------------------------------------------

    ch_renamed_busco_sequences = RENAME_BUSCO_SEQUENCES( 
        ch_busco_out.map { rec -> record(id: rec.id, fasta_files: rec.single_copy_faa.toSorted()) }
    )

    // each found busco ID, for each fasta file, in its own record
    // 
    ch_busco_proteins = ch_renamed_busco_sequences
                            .map { rec -> 
                                rec.renamed_fasta_files.collect { 
                                    fasta -> record(id: rec.id, busco_id: fasta.baseName, fasta: fasta)
                                }
                            }
                            // splitting each busco sequence in its own channel item
                            .flatMap()

    // -----------------------------------------------
    // GET LIST OF SINGLE COPY PROTEINS PRESENT IN AT LEAST min_presence_threshold %
    // -----------------------------------------------

    ch_out = GET_SINGLE_COPY_BUSCO_PROTEINS(
        ch_busco_out.map { rec -> rec.full_table }.toSortedList(),
        min_presence_threshold
    )

    // each valid busco ID in its own record
    ch_valid_busco_ids = ch_out.filtered_list
                            .map { file -> 
                                file.splitText().collect{ 
                                    busco_id -> record(busco_id: busco_id.strip()) 
                                }
                            }
                            .flatMap()
                            .unique() // just in case

    // keep only valid busco IDs
    ch_filtered_busco_proteins = ch_busco_proteins.join(ch_valid_busco_ids, by: 'busco_id')

    
    // -----------------------------------------------
    // FOR EACH BUSCO ID, CONCATENATE FASTA FROM ALL ORIGINAL FASTA FILES
    // -----------------------------------------------

    // group faste files corresponding to the same busco ID, throughout all original fasta files
    ch_grouped_busco_fasta_files = ch_filtered_busco_proteins
                                    .map { rec -> [rec.busco_id, rec] } // prepare groupBy
                                    .groupBy()
                                    .map { busco_id, recs -> 
                                        record(
                                            id: busco_id,
                                            fasta_files: recs.collect{ rec -> rec.fasta }.toSorted()
                                        )
                                    }

    ch_busco_files_to_concat = ch_grouped_busco_fasta_files
                                .filter{ rec -> rec.fasta_files.size() > 1 }

    ch_single_busco_files    = ch_grouped_busco_fasta_files
                                .filter{ rec -> rec.fasta_files.size() == 1 }
                                .map { rec -> record(id: rec.id, fasta: rec.fasta_files[0]) }

    ch_concat_out = CONCAT_SEQUENCES( ch_busco_files_to_concat )
        
    ch_busco_sequences = ch_concat_out.mix(ch_single_busco_files)

    emit:
    concatenated_sequences      = ch_busco_sequences
    busco_frac_presence_distrib = ch_out.distribution

}
