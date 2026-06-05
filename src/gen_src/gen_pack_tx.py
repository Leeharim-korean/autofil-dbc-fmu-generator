#!/usr/bin/env python3
# -*- coding: utf-8 -*-

# 사용 예시 : python gen_pack_tx.py
# python gen_pack_tx.py --json my.json --out-h MyPack.h --out-c MyPack.c

"""
현재 작업 디렉터리(CWD) 기준:
 - 입력:  ./output_Project.json   (옵션으로 --json 경로 지정 가능)
 - 출력:  ./Pack_Tx_Counter_autogen.h, ./Pack_Tx_Counter_autogen.c
규칙:
 - messages[*] 중 txNode == "ECU1" 그리고 GenMsgCycleTime > 0 인 항목만 대상으로 생성
 - H: extern int id_0xXXX_period/delay; 를 // gen section으로 래핑
 - C: 전역 id_0xXXX_tx_flag, id_0xXXX_period/delay 정의 + Pack_Tx_Counter() 본문 생성
"""

import json
import argparse
from pathlib import Path

# -------------------- 설정값 --------------------
DEFAULT_JSON = "Project_for_paper_none_dem.json"
OUT_H_NAME = "Pack_Tx_Counter_ver2.h"
OUT_C_NAME = "Pack_Tx_Counter_ver2.c"
HEADER_GUARD = "__PACK_TX_COUNTER_VER2_H_"
FUNC_NAME = "Pack_Tx_Counter"   # 필요 시 바꾸세요
# ------------------------------------------------

def hx(mid: int) -> str:
    return f"0x{mid:X}"

def load_msgs(json_path: Path):
    with open(json_path, "r", encoding="utf-8") as f:
        data = json.load(f)
    # ECU1 + CycleTime > 0 만 사용
    def valid(m):
        if not isinstance(m, dict):
            return False
        if m.get("txNode") != "ECU1":
            return False
        cyc = m.get("GenMsgCycleTime", 0) or 0
        try:
            cyc = int(cyc)
        except Exception:
            cyc = 0
        return cyc > 0
    msgs = [m for m in data.get("messages", []) if valid(m) and isinstance(m.get("id"), int)]
    msgs.sort(key=lambda m: m["id"])
    return msgs

def write_h(ids, out_h_path: Path):
    lines = []
    lines.append(f"#ifndef {HEADER_GUARD}")
    lines.append(f"#define {HEADER_GUARD}")
    # lines.append("")
    # lines.append("// gen section start")
    # lines.append("// reference")
    # lines.append("// extern int id_<hex_value>_period;")
    # lines.append("// extern int id_<hex_value>_delay;")
    # for mid in ids:
    #     h = hx(mid)
    #     lines.append(f"extern int id_{h}_period;")
    #     lines.append(f"extern int id_{h}_delay;")
    # lines.append("// gen section end")
    lines.append("")
    lines.append(f"void {FUNC_NAME}(void);")
    lines.append("// gen section start")
    lines.append("// reference")
    lines.append("// void id_<hex_value>_Tx_flag(int *flag);")
    for mid in ids:
        h = hx(mid)
        lines.append(f"void id_{h}_Tx_flag(int *flag);")
    lines.append("// gen section end")
    lines.append("")
    lines.append(f"#endif // {HEADER_GUARD}")
    out_h_path.write_text("\n".join(lines), encoding="utf-8")

def write_c(ids, timing, out_c_path: Path, out_h_name: str):
    lines = []
    lines.append(f'#include "{out_h_name}"')
    lines.append("")
    lines.append("#define FIXED_STEP_MICROSEC 10")
    lines.append("")
    lines.append("int pack_cnt = 0;")
    lines.append("")
    # period/delay 정의
    lines.append("// Auto-defined periods/delays from JSON.")
    for mid in ids:
        per, dly = timing[mid]
        lines.append(f"const int id_{hx(mid)}_period = {per}*1000/FIXED_STEP_MICROSEC;")
        lines.append(f"const int id_{hx(mid)}_delay  = {dly}*1000/FIXED_STEP_MICROSEC;")
    lines.append("")
    # 전역 tx_flag
    lines.append("// gen section start")
    lines.append("// reference")
    lines.append("// int id_<hex_value>_tx_flag = 0;")
    for mid in ids:
        lines.append(f"int id_{hx(mid)}_tx_flag = 0;")
    lines.append("// gen section end")
    lines.append("")
    # 함수
    lines.append(f"void {FUNC_NAME}(void)")
    lines.append("{")
    lines.append("    // gen section start")
    lines.append("    // reference")
    lines.append("    // id_<hex_value>_tx_flag = 0;")
    for mid in ids:
        lines.append(f"    id_{hx(mid)}_tx_flag = 0;")
    lines.append("    // gen section end")
    lines.append("")
    lines.append("    // gen section start")
    lines.append("    // reference")
    lines.append("    // if(pack_cnt >= id_<hex_value>_period && (pack_cnt%id_<hex_value>_period) == id_<hex_value>_delay)")
    lines.append("    // {")
    lines.append("    //     id_<hex_value>_tx_flag = 1;")
    lines.append("    // }")
    for mid in ids:
        h = hx(mid)
        lines.append(f"    if(pack_cnt >= id_{h}_period && (pack_cnt % id_{h}_period) == id_{h}_delay)")
        lines.append("    {")
        lines.append(f"        id_{h}_tx_flag = 1;")
        lines.append("    }")
    lines.append("    // gen section end")
    lines.append("")
    lines.append("    pack_cnt++;")
    lines.append("}")
    lines.append("")
    lines.append("// gen section start")
    lines.append("// reference")
    lines.append("// void id_<hex_value>_Tx_flag(int *flag)")
    lines.append("// {")
    lines.append("//     *flag = id_<hex_value>_Tx_flag;")
    lines.append("// }")
    lines.append("")
    for mid in ids:
        h = hx(mid)
        lines.append(f"void id_{h}_Tx_flag(int *flag)")
        lines.append("{")
        lines.append(f"    *flag = id_{h}_tx_flag;")
        lines.append("}")
        lines.append("")
    lines.append("// gen section end")
    out_c_path.write_text("\n".join(lines), encoding="utf-8")

def main():
    parser = argparse.ArgumentParser(description="Generate C/H from JSON (ECU1 & GenMsgCycleTime>0). Paths are relative to script run-directory.")
    parser.add_argument("--json", default=DEFAULT_JSON, help="입력 JSON 경로 (기본: ./output_Project.json)")
    parser.add_argument("--out-h", default=OUT_H_NAME, help="출력 헤더 파일명 (기본: Pack_Tx_Counter_autogen.h)")
    parser.add_argument("--out-c", default=OUT_C_NAME, help="출력 C 파일명 (기본: Pack_Tx_Counter_autogen.c)")
    args = parser.parse_args()

    # CWD 기준 경로
    cwd = Path.cwd()
    json_path = (cwd / args.json).resolve()
    out_h_path = (cwd / args.out_h).resolve()
    out_c_path = (cwd / args.out_c).resolve()

    msgs = load_msgs(json_path)
    ids = [m["id"] for m in msgs]
    timing = {m["id"]: (int(m.get("GenMsgCycleTime", 0) or 0),
                        int(m.get("GenMsgDelayTime", 0) or 0)) for m in msgs}

    write_h(ids, out_h_path)
    write_c(ids, timing, out_c_path, out_h_path.name)

    print(f"[OK] JSON: {json_path.name}")
    print(f"[OK] Generated: {out_h_path.name}, {out_c_path.name}")

if __name__ == "__main__":
    main()
