#!/usr/bin/env python3

import argparse
import logging
from pathlib import Path

import pandas as pd

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

OUTFILE = "filtered_single_copy_proteins.txt"

BUSCO_FULL_TABLE_COLUMNS = [
    "busco_id",
    "status",
    "sequence",
    "score",
    "length",
    "orthodb_url",
    "description",
]


#####################################################
#####################################################
# FUNCTIONS
#####################################################
#####################################################


def parse_args():
    parser = argparse.ArgumentParser(description="Extract single copy proteins")
    parser.add_argument(
        "--full-tables",
        type=Path,
        dest="full_tables",
        nargs="+",
        required=True,
        help="List of BUSCO full tables",
    )
    parser.add_argument(
        "--presence-threshold",
        type=float,
        dest="presence_threshold",
        required=True,
        help="Mininum percentage of presence among the set of species",
    )
    return parser.parse_args()


def parse_busco_full_table(file: Path) -> pd.DataFrame:
    df = pd.read_csv(file, sep="\t", comment="#", names=BUSCO_FULL_TABLE_COLUMNS)
    # keeping only complete (single copy) proteins
    df = df[df["status"] == "Complete"]
    # keeping only columns of interest
    df = df[["busco_id"]]
    # adding column storing original file name
    df["filestem"] = file.name.replace(".full_table.tsv", "")
    return df


def get_valid_busco_ids(df: pd.DataFrame, presence_threshold: float) -> list[str]:
    nb_tables = len(df["filestem"].unique())
    # calculating total number of occurrences per busco_id across all tables
    busco_id_counts = df.groupby("busco_id")["filestem"].agg("count")
    # getting BUSCO ids that are present in at least `presence_threshold`*100% of the tables
    return busco_id_counts[
        busco_id_counts.div(nb_tables) >= presence_threshold
    ].index.tolist()


#####################################################
#####################################################
# MAIN
#####################################################
#####################################################


def main():
    args = parse_args()

    logger.info("Parsing full tables")

    df = pd.concat(
        [parse_busco_full_table(file) for file in args.full_tables],
        ignore_index=True,
    )

    valid_busco_ids = get_valid_busco_ids(df, args.presence_threshold)

    # filtering tables to keep only valid BUSCO ids
    filtered_single_copy_proteins = df[df["busco_id"].isin(valid_busco_ids)]["busco_id"].tolist()

    with open(OUTFILE, "w") as f:
        f.write("\n".join(filtered_single_copy_proteins))
    

    logger.info("Done")


if __name__ == "__main__":
    main()
