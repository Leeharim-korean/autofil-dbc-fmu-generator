#!/usr/bin/env python3
"""
Unpack-style C/H generator.
Replicates the exact formatting pattern of Unpack_ver2.c/.h the user shared.

Input spec (JSON):
{
  "header_guard": "_UNPACK_AUTO_H_",
  "hex_macro": "HEX2DEC",
  "frames": [
    {
      "name": "DoorLamp",
      "id_define": "DOORLAMP_ID",
      "id_value": 100,
      "outputs": [
        {"var": "pre_DoorLamp_data", "start_byte": 0, "bytes": 4}
      ]
    },
    {
      "name": "HeadFogLamp",
      "id_define": "HEADFOGLAMP_ID",
      "id_value": 102,
      "outputs": [
        {"var": "pre_HeadLamp_data", "start_byte": 0, "bytes": 4},
        {"var": "pre_FogLamp_data", "start_byte": 4, "bytes": 4}
      ]
    }
  ]
}

Usage:
  python unpack_gen.py spec.json -o out_dir
"""
import os, sys, json, datetime

def gen_header(spec):
    guard = spec.get("header_guard", "_UNPACK_AUTO_H_")
    hex_macro = spec.get("hex_macro", "HEX2DEC")
    frames = spec["frames"]

    lines = []
    lines.append(f"#ifndef {guard}")
    lines.append(f"#define {guard}")
    lines.append("")
    lines.append(f"#define {hex_macro}(a) ( ((a) > 96) ? ((a) - 87) : ((a) - 48) )")
    lines.append("")
    # ID defines
    for fr in frames:
        lines.append(f"#define {fr['id_define']: <30} {fr['id_value']}")
    lines.append("")
    # Prototypes
    for fr in frames:
        outs = fr["outputs"]
        out_params = []
        if len(outs) == 1:
            out_params = ["int* output"]
        else:
            out_params = [f"int* output{i+1}" for i in range(len(outs))]
        proto = f"int {fr['name']}_Unpack(int sof, int input_id, int FD, int dlc, unsigned char* data, " + ", ".join(out_params) + ");"
        lines.append(proto)
    lines.append("")
    lines.append("#endif")
    return "\n".join(lines)

def nibble_index(byte_index, high=True):
    # In the given format, bytes are encoded as "HH:HH:HH:..."
    # For byte b: high nibble at 3*b + 0, low nibble at 3*b + 1
    return 3*byte_index + (0 if high else 1)

def gen_unpack_body_for_output(hex_macro, var, start_byte, num_bytes):
    # Creates lines like:
    #   pre_X += (HEX2DEC(data[0])) << 28;
    # ... matching the exact pattern seen
    shifts = list(range(num_bytes*8 - 4, -4, -4))  # 28,24,...,0 for 4 bytes
    lines = []
    lines.append(f"        {var} = 0;")
    # For each byte b within the field:
    # high then low nibble
    b_list = [start_byte + i for i in range(num_bytes)]
    nibs = []
    for b in b_list:
        nibs.append((nibble_index(b, True), 4))   # high nibble contributes << (pos)
        nibs.append((nibble_index(b, False), 0))  # low nibble contributes << (pos-4 within that byte)
    # Map shifts to nibs in order
    for (idx, (di, _shift_offset)), shift in zip(enumerate(nibs), shifts):
        # We are mapping topmost nibble to highest shift, etc.
        pass
    # Simple approach: enumerate top down
    # We'll reconstruct nibble list for 4 bytes: [B0H, B0L, B1H, B1L, B2H,B2L,B3H,B3L]
    nibs = []
    for b in b_list:
        nibs.append(nibble_index(b, True))
        nibs.append(nibble_index(b, False))
    # Now pair with shifts
    for di, sh in zip(nibs, shifts):
        lines.append(f"        {var} += ({hex_macro}(data[{di}])) << {sh};")
    return "\n".join(lines)

def gen_source(spec):
    hex_macro = spec.get("hex_macro", "HEX2DEC")
    frames = spec["frames"]
    guard = spec.get("header_guard", "_UNPACK_AUTO_H_")
    header_basename = spec.get("header_name", "Unpack_auto.h")
    header_include = header_basename

    # Collect all pre_* vars
    pre_vars = []
    for fr in frames:
        for o in fr["outputs"]:
            if o["var"] not in pre_vars:
                pre_vars.append(o["var"])

    lines = []
    lines.append(f'#include "{header_include}"')
    lines.append('#include "string.h"')
    lines.append("")
    # pre_* declarations
    for v in pre_vars:
        lines.append(f"int {v};")
    lines.append("")

    # Function bodies
    for fr in frames:
        # signature
        outs = fr["outputs"]
        out_params = []
        if len(outs) == 1:
            out_params = ["int* output"]
        else:
            out_params = [f"int* output{i+1}" for i in range(len(outs))]
        lines.append(f"int {fr['name']}_Unpack(int sof, int input_id, int FD, int dlc, unsigned char* data, " + ", ".join(out_params) + ")")
        lines.append("{")
        lines.append("    int length;")
        lines.append("    int ret=0;")
        lines.append("")
        lines.append("    if( dlc > FD*56 + 8 )")
        lines.append("        ret = 1; // CAN & CAN FD dlc error")
        lines.append("")
        lines.append("    length = strlen(data);  // include ':'")
        lines.append("")
        lines.append("    // Format error check")
        lines.append("    for(int i = 0; i<length; i++){")
        lines.append("        if(i%3 == 2){")
        lines.append("            if(data[i] != 58) ")
        lines.append("                ret = 1;")
        lines.append("        }")
        lines.append("        else{")
        lines.append("            if( (data[i] < 48) || ((data[i] > 57) && (data[i] < 97)) || (data[i] > 102) )")
        lines.append("                ret = 1;")
        lines.append("        }")
        lines.append("    }")
        lines.append("")
        lines.append(f"    if( ( 0 == sof ) || ( input_id != {fr['id_define']} ) )")
        lines.append("    {")
        lines.append("        ret = 1;")
        # On invalid path, return previous values to outputs
        if len(outs) == 1:
            lines.append(f"        *output = {outs[0]['var']};")
        else:
            for i, o in enumerate(outs, start=1):
                lines.append(f"        *output{i} = {o['var']};")
        lines.append("    }")
        lines.append("    else")
        lines.append("    {")
        # Build each output body
        for o in outs:
            body = gen_unpack_body_for_output(hex_macro, o["var"], o["start_byte"], o["bytes"])
            lines.append(body)
            lines.append("")
        # Assign outputs
        if len(outs) == 1:
            lines.append(f"        *output = {outs[0]['var']};")
        else:
            for i, o in enumerate(outs, start=1):
                lines.append(f"        *output{i} = {o['var']};")
        lines.append("    }")
        lines.append(" ")
        lines.append("    return ret;")
        lines.append("}")
        lines.append("")

    return "\n".join(lines)

def main():
    if len(sys.argv) < 2:
        print("Usage: python unpack_gen.py spec.json [-o out_dir]")
        sys.exit(1)
    spec_path = sys.argv[1]
    out_dir = "."
    if "-o" in sys.argv:
        try:
            out_dir = sys.argv[sys.argv.index("-o")+1]
        except Exception:
            pass
    os.makedirs(out_dir, exist_ok=True)
    with open(spec_path, "r", encoding="utf-8") as f:
        spec = json.load(f)

    header_name = spec.get("header_name", "Unpack_auto.h")
    source_name = spec.get("source_name", "Unpack_auto.c")
    hdr = gen_header(spec)
    src = gen_source(spec)

    with open(os.path.join(out_dir, header_name), "w", encoding="utf-8") as f:
        f.write(hdr)
    with open(os.path.join(out_dir, source_name), "w", encoding="utf-8") as f:
        f.write(src)
    print("Generated:", os.path.join(out_dir, header_name))
    print("Generated:", os.path.join(out_dir, source_name))

if __name__ == "__main__":
    main()
