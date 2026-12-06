#!/usr/bin/env python3
"""
Plot Vehicle* event spawn coordinates from cfgeventspawns.xml on the Sakhal map.
"""

import json
import xml.etree.ElementTree as ET
from argparse import ArgumentParser
from collections import Counter
from datetime import datetime
from pathlib import Path

import matplotlib.pyplot as plt

SCRIPT_DIR = Path(__file__).resolve().parent
ASSETS = SCRIPT_DIR.parent / "assets"
MISSION = SCRIPT_DIR.parents[1] / "mpmissions" / "dayzOffline.sakhal"
DEFAULT_BACKGROUND_IMAGE = ASSETS / "sakhal-map-background.png"
DEFAULT_BACKGROUND_WORLD_BOUNDS = tuple(
    json.loads((ASSETS / "sakhal-map-settings.json").read_text(encoding="utf-8"))["background_bounds"]
)


def compact_vehicle_label(event_name):
    label = event_name.removeprefix("Vehicle")
    if label.endswith("Helicopter"):
        label = label.removesuffix("Helicopter").strip()
        return f"{label} Heli" if label else "Heli"
    return label or event_name


def load_vehicle_spawns(xml_file_path, source="all", include_inactive=False, land_only=False, event_filter=None):
    tree = ET.parse(xml_file_path)
    root = tree.getroot()
    mission_dir = Path(xml_file_path).parent
    event_sources = {}
    event_files = [("vanilla", mission_dir / "db" / "events.xml")]
    economy_core = mission_dir / "cfgeconomycore.xml"
    if economy_core.is_file():
        for entry in ET.parse(economy_core).getroot().findall("ce"):
            folder = entry.attrib["folder"]
            for file in entry.findall("file[@type='events']"):
                origin = "expansion" if folder == "expansion_ce" else "custom"
                event_files.append((origin, mission_dir / folder / file.attrib["name"]))

    for origin, event_file in event_files:
        for event in ET.parse(event_file).getroot().findall("./event"):
            name = event.attrib["name"]
            previously_active = event_sources.get(name, (None, False))[1]
            active = event.findtext("active")
            event_sources[name] = (origin, active.strip() == "1" if active is not None else previously_active)

    points = []
    for event in root.findall("./event"):
        event_name = event.attrib.get("name", "")
        if not event_name.startswith("Vehicle"):
            continue
        if event_filter and event_name not in event_filter:
            continue
        event_info = event_sources.get(event_name)
        if event_info is None or (source != "all" and event_info[0] != source):
            continue
        if not include_inactive and not event_info[1]:
            continue
        if land_only and any(word in event_name for word in ("Boat", "Helicopter")):
            continue

        for pos in event.findall("./pos"):
            x = pos.attrib.get("x")
            z = pos.attrib.get("z")
            if x is None or z is None:
                continue

            points.append(
                {
                    "event_name": event_name,
                    "label": compact_vehicle_label(event_name),
                    "x": float(x),
                    "z": float(z),
                    "a": pos.attrib.get("a"),
                }
            )

    return points


def plot_vehicle_spawns(
    xml_file_path,
    output_dir,
    label_points=True,
    focus_region=None,
    background_bounds=None,
    label_full_names=False,
    source="all",
    include_inactive=False,
    land_only=False,
    event_filter=None,
):
    points = load_vehicle_spawns(xml_file_path, source, include_inactive, land_only, event_filter)
    if not points:
        print(f"No Vehicle* spawn points found in: {xml_file_path}")
        return False

    fig, ax = plt.subplots(figsize=(13, 11), dpi=150)
    image_bounds = background_bounds if background_bounds is not None else DEFAULT_BACKGROUND_WORLD_BOUNDS

    if DEFAULT_BACKGROUND_IMAGE.exists():
        background = plt.imread(DEFAULT_BACKGROUND_IMAGE)
        ax.imshow(background, extent=image_bounds, origin="upper")
    else:
        print(f"Background image not found: {DEFAULT_BACKGROUND_IMAGE}")

    event_names = sorted({point["event_name"] for point in points})
    color_map = plt.get_cmap("tab20", len(event_names))
    colors_by_event = {
        event_name: color_map(index)
        for index, event_name in enumerate(event_names)
    }

    for event_name in event_names:
        event_points = [point for point in points if point["event_name"] == event_name]
        ax.scatter(
            [point["x"] for point in event_points],
            [point["z"] for point in event_points],
            label=f"{compact_vehicle_label(event_name)} ({len(event_points)})",
            c=[colors_by_event[event_name]],
            s=28,
            alpha=0.9,
            edgecolors="black",
            linewidth=0.45,
            zorder=5,
        )

    if label_points:
        for index, point in enumerate(points):
            # Spread label anchors slightly so stacked or nearby points remain inspectable.
            offset_x = 4 + (index % 3) * 6
            offset_y = 4 + ((index // 3) % 3) * 5
            label = point["event_name"] if label_full_names else point["label"]
            ax.annotate(
                label,
                (point["x"], point["z"]),
                fontsize=5.5,
                xytext=(offset_x, offset_y),
                textcoords="offset points",
                bbox=dict(facecolor="white", alpha=0.72, edgecolor="none", pad=1.1),
                zorder=6,
            )

    if focus_region:
        min_x, max_x, min_z, max_z = focus_region
    else:
        min_x, max_x, min_z, max_z = image_bounds

    ax.set_xlim(min_x, max_x)
    ax.set_ylim(min_z, max_z)
    ax.set_aspect("equal", adjustable="box")
    ax.grid(True, alpha=0.3, linestyle="--")
    ax.set_xlabel("X Coordinate (meters)")
    ax.set_ylabel("Z Coordinate (meters)")
    scope = "ground vehicle" if land_only else "vehicle"
    selection = ", ".join(map(compact_vehicle_label, event_filter)) if event_filter else f"{source} {scope}"
    ax.set_title(f"Sakhal {selection} spawn sites")
    ax.legend(
        loc="upper left",
        bbox_to_anchor=(1.01, 1.0),
        fontsize=6,
        title="Vehicle Type",
        title_fontsize=7,
        framealpha=0.9,
    )

    timestamp = datetime.now().strftime("%Y%m%d%H%M%S")
    suffix = "-".join(name for name in event_names) if event_filter else ("ground" if land_only else "all")
    output_path = Path(output_dir) / f"VehicleSpawns-{source}-{suffix}-{timestamp}.png"

    plt.tight_layout()
    output_path.parent.mkdir(parents=True, exist_ok=True)
    plt.savefig(output_path, dpi=200, bbox_inches="tight")
    plt.close()

    counts_by_event = Counter(point["event_name"] for point in points)
    print(f"Plot saved to: {output_path}")
    print(f"Total Vehicle* spawn points plotted: {len(points)}")
    for event_name, count in sorted(counts_by_event.items()):
        print(f"{event_name}: {count}")
    return True


def main():
    parser = ArgumentParser(description="Plot configured vehicle event spawns on Sakhal.")
    parser.add_argument(
        "--xml",
        type=Path,
        default=MISSION / "cfgeventspawns.xml",
        help="Path to cfgeventspawns.xml.",
    )
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=SCRIPT_DIR / "output",
        help="Directory to save the output image.",
    )
    parser.add_argument(
        "--no-labels",
        action="store_true",
        help="Do not label individual vehicle spawn points.",
    )
    parser.add_argument("--source", choices=("all", "vanilla", "expansion", "custom"), default="all")
    parser.add_argument("--event", action="append", help="Show a specific event name. Repeat to show multiple events.")
    parser.add_argument("--land-only", action="store_true", help="Exclude boats and aircraft.")
    parser.add_argument("--include-inactive", action="store_true", help="Show disabled vehicle events too.")
    parser.add_argument(
        "--full-labels",
        action="store_true",
        help="Use full event names for point labels.",
    )
    parser.add_argument(
        "--focus-region",
        nargs=4,
        type=float,
        metavar=("MIN_X", "MAX_X", "MIN_Z", "MAX_Z"),
        help="Zoom to a specific map region.",
    )
    parser.add_argument(
        "--background-bounds",
        nargs=4,
        type=float,
        metavar=("MIN_X", "MAX_X", "MIN_Z", "MAX_Z"),
        help="World-coordinate bounds to map the background image onto.",
    )
    args = parser.parse_args()

    plotted = plot_vehicle_spawns(
        xml_file_path=args.xml,
        output_dir=args.output_dir,
        label_points=not args.no_labels,
        focus_region=tuple(args.focus_region) if args.focus_region else None,
        background_bounds=tuple(args.background_bounds) if args.background_bounds else None,
        label_full_names=args.full_labels,
        source=args.source,
        include_inactive=args.include_inactive,
        land_only=args.land_only,
        event_filter=args.event,
    )
    return 0 if plotted else 1


if __name__ == "__main__":
    raise SystemExit(main())
