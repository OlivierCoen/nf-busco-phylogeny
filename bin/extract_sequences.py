#!/usr/bin/env python3

import argparse
import logging
from pathlib import Path

import pandas as pd
from Bio import SeqIO

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)


#####################################################
#####################################################
# FUNCTIONS
#####################################################
#####################################################


def parse_args():
    parser = argparse.ArgumentParser(description="Extract single copy proteins")
    parser.add_argument(
        "--fasta",
        type=Path,
        dest="fasta",
        required=True,
        help="Fasta file",
    )
    parser.add_argument(
        "--valid-busco-full-table",
        type=Path,
        dest="valid_busco_full_table",
        required=True,
        help="Concatenated full table for all files containing valid BUSCO entries",
    )
    parser.add_argument(
        "--out",
        type=Path,
        dest="outfile",
        required=True,
        help="Output fasta file",
    )
    return parser.parse_args()


def get_entries_to_extract(file: Path, filestem: str) -> list[str]:
    df = pd.read_csv(file, sep="\t", header=0)
    # restricting to this file
    return df[df["filestem"] == filestem]["sequence"].unique().tolist()


#####################################################
#####################################################
# MAIN
#####################################################
#####################################################


def main():
    args = parse_args()

    logger.info("Parsing full table")
    entries_to_extract = get_entries_to_extract(
        args.valid_busco_full_table, args.fasta.stem
    )
    print(entries_to_extract)
    records = []
    for record in SeqIO.parse(args.fasta, "fasta"):
        if record.id in entries_to_extract:
            records.append(record)

    logger.info(f"Writing {len(records)} records to {args.outfile}")
    SeqIO.write(records, args.outfile, "fasta")

    logger.info("Done")


if __name__ == "__main__":
    main()
