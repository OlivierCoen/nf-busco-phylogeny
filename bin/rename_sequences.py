#!/usr/bin/env python3

import argparse
import logging
from pathlib import Path

from Bio import SeqIO

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)


#####################################################
# FUNCTIONS
#####################################################


def parse_args():
    parser = argparse.ArgumentParser(description="Rename sequences of Fasta files")
    parser.add_argument(
        "--fastas",
        nargs="+",
        type=Path,
        dest="fasta_files",
        required=True,
        help="Fasta file",
    )
    parser.add_argument(
        "--new-id",
        type=str,
        dest="new_id",
        required=True,
        help="New ID",
    )
    parser.add_argument(
        "--outdir",
        type=Path,
        required=True
    )
    return parser.parse_args()


#####################################################
#####################################################
# MAIN
#####################################################
#####################################################


def main():
    args = parse_args()

    logger.info("Renaming fasta sequence")

    for file in args.fasta_files:
        record = SeqIO.read(file, "fasta")
    
        record.id = args.new_id
        record.description = ""
        outfile = Path(args.outdir) / file
        SeqIO.write(record, outfile, "fasta")

    logger.info("Done")


if __name__ == "__main__":
    main()
