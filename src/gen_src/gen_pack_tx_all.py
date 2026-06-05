#!/usr/bin/env python3
# -*- coding: utf-8 -*-

# 사용 예시:
#   python gen_pack_tx_all.py
#   python gen_pack_tx_all.py --json my.json
#   python gen_pack_tx_all.py --ecus ECU1,ECU2 --out-h-tpl MyPack_{ecu}.h --out-c-tpl MyPack_{ecu}.c
#
# 동작 개요:
#  - messages[*] 중 txNode ∈ {ECU1..ECU4} 이고 GenMsgCycleTime > 0 인 항목만 대상
#  - ECU별로 헤더/소스 한 쌍 생성 (기본: Pack_Tx_Counter_ver2_{ecu}.h/.c)
#  - 링킹 충돌 방지를 위해 모든 심볼에 ECU 프리픽스 부여 (예: ECU1_id_0x101_tx_flag)
#  - 주기/지연은 FIXED_STEP_MICROSEC=10 기준으로 tick으로 변환

import json
import argparse
from pathlib import Path

# -------------------- 기본 설정 --------------------
DEFAULT_JSON     = "Project_for_paper_none_dem.json"
DEFAULT_ECUS     = ["ECU1", "ECU2", "ECU3", "ECU4"]
OUT_H_TPL        = "Pack_Tx_Counter_ver2_{ecu}.h"
OUT_C_TPL        = "Pack_Tx_Counter_ver2_{ecu}.c"
FUNC_NAME_TPL    = "Pack_Tx_Counter"   # ECU별 함수명
FIXED_STEP_US    = 10                        # FIXED_STEP_MICROSEC
# --------------------------------------------------

def hx(mid: int) -> str:
    return f"0x{mid:X}"

def load_msgs_grouped(json_path: Path, ecus):
    with open(json_path, "r", encoding="utf-8") as f:
        data = json.load(f)

    def valid_for(m, ecu):
        if not isinstance(m, dict):
            return False
        if m.get("txNode") != ecu:
            return False
        cyc = m.get("GenMsgCycleTime", 0) or 0
        try:
            cyc = int(cyc)
        except Exception:
            cyc = 0
        return cyc > 0 and isinstance(m.get("id"), int)

    grouped = {}
    for ecu in ecus:
        ms = [m for m in data.get("messages", []) if valid_for(m, ecu)]
        ms.sort(key=lambda m: m["id"])
        grouped[ecu] = ms
    return grouped

def write_h(ecu, ids, out_h_path: Path):
    header_guard = f"__PACK_TX_COUNTER_VER2_{ecu}_H_"
    func_name    = FUNC_NAME_TPL.format(ecu=ecu)
    prefix       = f"{ecu}_"

    lines = []
    lines.append(f"#ifndef {header_guard}")
    lines.append(f"#define {header_guard}")
    lines.append("")
    lines.append(f"void {func_name}(void);")
    lines.append("")
    lines.append("// gen section start")
    lines.append("// reference")
    lines.append("// void id_<hex_value>_Tx_flag(int *flag);")
    for mid in ids:
        h = hx(mid)
        lines.append(f"void id_{h}_Tx_flag(int *flag);")
    lines.append("// gen section end")
    lines.append("")
    lines.append(f"#endif // {header_guard}")

    out_h_path.write_text("\n".join(lines), encoding="utf-8")

def write_c(ecu, ids, timing, out_c_path: Path, out_h_name: str):
    func_name = FUNC_NAME_TPL.format(ecu=ecu)
    prefix    = f"{ecu}_"

    lines = []
    lines.append(f'#include "{out_h_name}"')
    lines.append("")
    lines.append(f"#define FIXED_STEP_MICROSEC {FIXED_STEP_US}")
    lines.append("")
    lines.append(f"int pack_cnt = 0;")
    lines.append("")
    # period/delay 정의 (const tick 단위)
    lines.append("// Auto-defined periods/delays from JSON. (tick unit)")
    for mid in ids:
        per_ms, dly_ms = timing[mid]
        lines.append(f"const int id_{hx(mid)}_period = {per_ms}*1000/FIXED_STEP_MICROSEC;")
        lines.append(f"const int id_{hx(mid)}_delay  = {dly_ms}*1000/FIXED_STEP_MICROSEC;")
    lines.append("")
    # 전역 tx_flag
    lines.append("// gen section start")
    lines.append("// reference")
    lines.append("// int <ECU>_id_<hex_value>_tx_flag = 0;")
    for mid in ids:
        lines.append(f"int id_{hx(mid)}_tx_flag = 0;")
    lines.append("// gen section end")
    lines.append("")
    # 함수 본문
    lines.append(f"void {func_name}(void)")
    lines.append("{")
    lines.append("    // gen section start")
    lines.append("    // reference")
    lines.append("    // <ECU>_id_<hex_value>_tx_flag = 0;")
    for mid in ids:
        lines.append(f"    id_{hx(mid)}_tx_flag = 0;")
    lines.append("    // gen section end")
    lines.append("")
    lines.append("    // gen section start")
    lines.append("    // reference")
    lines.append("    // if(<ECU>_pack_cnt >= <ECU>_id_<hex>_period &&")
    lines.append("    //    (<ECU>_pack_cnt % <ECU>_id_<hex>_period) == <ECU>_id_<hex>_delay)")
    lines.append("    // {")
    lines.append("    //     <ECU>_id_<hex>_tx_flag = 1;")
    lines.append("    // }")
    for mid in ids:
        h = hx(mid)
        lines.append(f"    if(pack_cnt >= id_{h}_period && "
                     f"(pack_cnt % id_{h}_period) == id_{h}_delay)")
        lines.append("    {")
        lines.append(f"        id_{h}_tx_flag = 1;")
        lines.append("    }")
    lines.append("    // gen section end")
    lines.append("")
    lines.append(f"    pack_cnt++;")
    lines.append("}")
    lines.append("")
    # Getter wrappers
    lines.append("// gen section start")
    lines.append("// reference")
    lines.append("// void <ECU>_id_<hex_value>_Tx_flag(int *flag)")
    lines.append("// {")
    lines.append("//     *flag = <ECU>_id_<hex_value>_tx_flag;")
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
    parser = argparse.ArgumentParser(
        description="ECU1~ECU4 대상으로 ECU별 C/H 자동 생성 (GenMsgCycleTime>0)."
    )
    parser.add_argument("--json", default=DEFAULT_JSON,
                        help="입력 JSON 경로 (기본: ./Project_for_paper_none_dem.json)")
    parser.add_argument("--ecus", default=",".join(DEFAULT_ECUS),
                        help="대상 ECU 목록(콤마 구분). 예: ECU1,ECU2,ECU3,ECU4")
    parser.add_argument("--out-h-tpl", default=OUT_H_TPL,
                        help="헤더 파일명 템플릿. {ecu} 자리표시자 사용. 예: Pack_Tx_Counter_ver2_{ecu}.h")
    parser.add_argument("--out-c-tpl", default=OUT_C_TPL,
                        help="소스 파일명 템플릿. {ecu} 자리표시자 사용. 예: Pack_Tx_Counter_ver2_{ecu}.c")
    args = parser.parse_args()

    ecus = [e.strip() for e in args.ecus.split(",") if e.strip()]
    cwd = Path.cwd()
    json_path = (cwd / args.json).resolve()

    grouped = load_msgs_grouped(json_path, ecus)

    for ecu in ecus:
        msgs = grouped.get(ecu, [])
        if not msgs:
            print(f"[SKIP] {ecu}: 대상 메시지가 없습니다 (txNode={ecu}, GenMsgCycleTime>0).")
            continue

        ids = [m["id"] for m in msgs]
        timing = {m["id"]: (int(m.get("GenMsgCycleTime", 0) or 0),
                            int(m.get("GenMsgDelayTime", 0) or 0)) for m in msgs}

        out_h_name = args.out_h_tpl.format(ecu=ecu)
        out_c_name = args.out_c_tpl.format(ecu=ecu)
        out_h_path = (cwd / out_h_name).resolve()
        out_c_path = (cwd / out_c_name).resolve()

        write_h(ecu, ids, out_h_path)
        write_c(ecu, ids, timing, out_c_path, out_h_path.name)

        print(f"[OK] {ecu}: Generated {out_h_path.name}, {out_c_path.name}")

    print(f"[OK] JSON: {json_path.name}")

if __name__ == "__main__":
    main()
