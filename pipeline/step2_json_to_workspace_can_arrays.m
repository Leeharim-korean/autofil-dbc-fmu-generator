function step2_json_to_workspace_can_arrays(jsonPath, varargin)
% STEP2: JSON -> Workspace CAN Array construction
% - Auto-extracts ECU nodes from JSON "nodes" field
% - Includes all functionality of build_from_json_all()

    % --- Load JSON ---
    S = jsondecode(fileread(jsonPath));

    % Sort alphabetically (ECU1, ECU2, ECU3...)
    ecu_list_all = sort(string(S.nodes));

    % Store in base workspace (reusable across steps)
    assignin('base', 'ECU_LIST', ecu_list_all);

    fprintf("\n[STEP2] Auto ECU list generated:\n");
    disp(ecu_list_all);

    % --- Get messages table ---
    msgs = S.messages;

    ecu_list_valid = strings(0,1);

    % --- Per-ECU processing ---
    for i = 1:length(ecu_list_all)
        ecu = ecu_list_all(i);

        % (1) Select Tx messages
        isTx = arrayfun(@(m) isfield(m,'txNode') && strcmp(m.txNode, ecu), msgs);
        M = msgs(isTx);

        if isempty(M)
            warning('%s: No Tx messages found, skipping.', ecu);
            continue
        end

        ecu_list_valid(end+1,1) = ecu;

        % --- SendType normalization ---
        sendTypes = arrayfun(@(m) normalizeSendType(getfield_or(m,'GenMsgSendType','NoMsgSendType')), M, 'uni', true);
        isCyc   = sendTypes == "Cyclic";
        isNoMsg = sendTypes == "NoMsgSendType";

        % --- Build arrays: All / Cyclic / NoMsgSendType ---
        [ids_all, hexs_all, di_all] = buildArrays(M);
        [ids_cyc, hexs_cyc, di_cyc] = buildArrays(M(isCyc));
        [ids_nm,  hexs_nm,  di_nm]  = buildArrays(M(isNoMsg));

        delays_nm = getDelayTimesMs(M(isNoMsg));

        % --- Assign to workspace ---
        assignin('base', (ecu + "_CAN_message_ID_Array"), ids_all);
        assignin('base', (ecu + "_naming_pack_Array"),    hexs_all);
        assignin('base', (ecu + "_naming_DI_CellArray"),  di_all);

        assignin('base', (ecu + "_Cyclic_ID_Array"),          ids_cyc);
        assignin('base', (ecu + "_Cyclic_naming_pack_Array"), hexs_cyc);
        assignin('base', (ecu + "_Cyclic_DI_CellArray"),      di_cyc);

        assignin('base', (ecu + "_NoMsgSendType_ID_Array"),          ids_nm);
        assignin('base', (ecu + "_NoMsgSendType_naming_pack_Array"), hexs_nm);
        assignin('base', (ecu + "_NoMsgSendType_DI_CellArray"),      di_nm);
        assignin('base', (ecu + "_NoMsgSendType_Delay_Array_ms"),    delays_nm);

        fprintf(" - %s: %d messages processed\n", ecu, numel(M));
    end

    assignin('base', 'ECU_LIST_VALID', ecu_list_valid);

    fprintf("\n[STEP2] JSON -> Workspace variable construction completed\n");
end


%% ----------------- Helper functions -----------------
function out = getfield_or(s, fname, defaultVal)
    if isfield(s, fname); out = s.(fname); else; out = defaultVal; end
end

function st = normalizeSendType(x)
    st = string(strtrim(string(x)));
    if any(strcmpi(st, ["cycle","cyclic"])),       st = "Cyclic";         return; end
    if any(strcmpi(st, ["nomsgsendtype","none"])), st = "NoMsgSendType";  return; end
    if strcmpi(st,"Cyclic"),          st = "Cyclic";         return; end
    if strcmpi(st,"NoMsgSendType"),   st = "NoMsgSendType";  return; end
    st = "NoMsgSendType";
end

function [ids, hexs, diCell] = buildArrays(M)
    if isempty(M)
        ids = strings(1,0);
        hexs = strings(1,0);
        diCell = strings(1,0);
        return;
    end
    ids  = string([M.id]);                        ids  = reshape(ids, 1, []);
    hexs = "0x" + upper(string(dec2hex([M.id]))); hexs = reshape(hexs, 1, []);
    diCell = strings(1, numel(M));

    for k = 1:numel(M)
        sigs = M(k).signals;
        if isstruct(sigs), names = string({sigs.name});
        else,              names = string(sigs);
        end
        names = makeValid(names);
        diCell(k) = join(names, ",");
    end
end

function out = makeValid(strs)
    v  = matlab.lang.makeValidName(cellstr(strs), 'ReplacementStyle','underscore');
    vu = matlab.lang.makeUniqueStrings(v, {}, namelengthmax);
    out = string(vu);
end

function delays = getDelayTimesMs(Mnm)
    if isempty(Mnm)
        delays = zeros(1,0,'double');
        return;
    end
    raw = arrayfun(@(m) getfield_or(m, 'GenMsgDelayTime', 0), Mnm, 'uni', true);
    delays = zeros(1, numel(raw), 'double');

    for i = 1:numel(raw)
        v = raw(i);
        if ischar(v) || isstring(v)
            t = str2double(string(v));
            if isnan(t), t = 0; end
            delays(i) = t;
        elseif isnumeric(v)
            delays(i) = double(v);
        else
            delays(i) = 0;
        end
    end
end
