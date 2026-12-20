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

NBINS = 1000
FRACTION_PRESENCE_ARGMAX_MARGIN = 0.05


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


def get_busco_frequence(df: pd.DataFrame, nb_tables: int) -> pd.Series:
    # calculating total number of occurrences per busco_id across all tables
    busco_id_counts = df.groupby("busco_id")["filestem"].agg("count")
    return busco_id_counts.div(nb_tables).rename("fraction")


def get_fraction_presence_argmax(fraction_presence: pd.Series) -> float:
    # asociae each busco ID to a histogram bin
    binned = pd.cut(fraction_presence, bins=NBINS)
    # get bin having the max count of busco IDs
    vc = binned.value_counts()
    argmax_bin = vc[vc == vc.max()]
    # return the lower bound of the bin
    return argmax_bin.index[0].left


def get_valid_busco_ids(fraction_presence: pd.Series, presence_threshold: float) -> list[str]:
    return fraction_presence[fraction_presence >= presence_threshold].index.tolist()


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

    nb_tables = len(args.full_tables)
    fraction_presence = get_busco_frequence(df, nb_tables) 

    if args.presence_threshold is not None:
        presence_threshold = args.presence_threshold
    else:
        argmax = get_fraction_presence_argmax(fraction_presence)
        # keeping a margin relative the max value
        presence_threshold = argmax - FRACTION_PRESENCE_ARGMAX_MARGIN

    valid_busco_ids = get_valid_busco_ids(fraction_presence, presence_threshold)

    with open(OUTFILE, "w") as f:
        f.write("\n".join(valid_busco_ids))
    

    logger.info("Done")


if __name__ == "__main__":
    main()
