import xml.etree.ElementTree as ET
import math
from argparse import ArgumentParser
from pathlib import Path

def is_inside_circle(x, z, circle_x, circle_z, circle_radius):
    distance = math.sqrt((x - circle_x)**2 + (z - circle_z)**2)
    return distance <= circle_radius

def update_xml_values(file_path, multiplier, circle_x, circle_z, circle_radius):
    tree = ET.parse(file_path)
    root = tree.getroot()

    for zone in root.findall('.//zone'):
        x = float(zone.get('x'))
        z = float(zone.get('z'))

        # Only update if the point is outside the circle
        if not is_inside_circle(x, z, circle_x, circle_z, circle_radius):
            dmin = int(zone.get('dmin'))
            dmax = int(zone.get('dmax'))

            new_dmin = math.ceil(dmin * multiplier)
            new_dmax = math.ceil(dmax * multiplier)

            zone.set('dmin', str(new_dmin))
            zone.set('dmax', str(new_dmax))

    tree.write(file_path, encoding='UTF-8', xml_declaration=True)

def main():
    mission = Path(__file__).resolve().parents[2] / 'mpmissions' / 'dayzOffline.sakhal'
    parser = ArgumentParser(description='Scale zombie territory counts outside a circle.')
    parser.add_argument('--xml', type=Path, default=mission / 'env' / 'zombie_territories.xml')
    parser.add_argument('--multiplier', required=True, type=float)
    parser.add_argument('--circle', required=True, nargs=3, type=float, metavar=('X', 'Z', 'RADIUS'))
    args = parser.parse_args()
    update_xml_values(args.xml, args.multiplier, *args.circle)
    print(f"Updated {args.xml} with multiplier {args.multiplier} outside the specified circle.")


if __name__ == '__main__':
    main()
