import re

log_path = "run_sdf.log"
pdk_path = "caravel_mgmt_soc_litex/verilog/cvc-pdk/sky130_fd_sc_hd.v"

pat = re.compile(r'sky130_fd_sc_hd\.v\((\d+)\)\s+ERROR\*\*\s+\[777\]\s+specparam or path element (\w+) not defined or not wire')
with open(log_path) as f:
    log_text = f.read()

usages = sorted(set((int(m.group(1)), m.group(2)) for m in pat.finditer(log_text)))
print(f"Found {len(usages)} distinct (line, name) error entries in log")
for u in usages:
    print("  usage:", u)

with open(pdk_path) as f:
    lines = f.readlines()

decl_additions = {}
for usage_lineno, name in usages:
    idx = usage_lineno - 1
    found_decl = None
    j = idx
    while j >= 0:
        line = lines[j]
        if re.match(r'^\s*module\s+\S', line):
            break
        if re.match(r'^\s*wire\s+\w+(\s*,\s*\w+)+\s*;\s*$', line) and 'COND' in line:
            found_decl = j
            break
        j -= 1
    if found_decl is None:
        print(f"  WARNING: could not find declaration line for '{name}' used at line {usage_lineno}")
        continue
    existing = re.split(r'[,\s;]+', lines[found_decl])
    if name in existing:
        print(f"  '{name}' already present at line {found_decl+1}, skipping")
        continue
    decl_additions.setdefault(found_decl, set()).add(name)
    print(f"  will add '{name}' to declaration at line {found_decl+1}")

count = 0
for idx, names in decl_additions.items():
    line = lines[idx]
    stripped = line.rstrip('\n').rstrip()
    assert stripped.endswith(';'), f"line {idx+1} doesn't end with ';': {stripped!r}"
    new_names = ', '.join(sorted(names))
    lines[idx] = stripped[:-1] + f', {new_names};\n'
    count += len(names)

with open(pdk_path, 'w') as f:
    f.writelines(lines)

print(f"DONE: patched {len(decl_additions)} declaration lines, added {count} missing identifiers total")
