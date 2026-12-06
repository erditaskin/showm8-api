"""Convert DB-IP Country Lite CSV from stdin into Nginx rules for Türkiye."""
import csv
import ipaddress
import sys

networks = {4: [], 6: []}
for start, end, country in csv.reader(sys.stdin):
    if country != "TR":
        continue
    first, last = ipaddress.ip_address(start), ipaddress.ip_address(end)
    networks[first.version].extend(ipaddress.summarize_address_range(first, last))

if not networks[4]:
    raise SystemExit("DB-IP input did not contain Turkish IPv4 ranges")

for ranges in networks.values():
    for network in ipaddress.collapse_addresses(ranges):
        print(f"{network} TR;")
