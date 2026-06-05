function modelPath = build_from_json_all(jsonPath, varargin)
% ECU1 Tx messages -> split into All/Cyclic/NoMsgSendType and generate:
%  - ID, HEX, DI arrays
%  - (New) GenMsgDelayTime array for NoMsgSendType

    ecu_list = {'ECU1','ECU2','ECU3','ECU4'};
    for i = 1:length(ecu_list)
        p = inputParser;
        addParameter(p,'ModelName',ecu_list(i), @(s)ischar(s)||isstring(s));
        parse(p,varargin{:});
        modelName = string(p.Results.ModelName);

        S    = jsondecode(fileread(jsonPath));
        msgs = S.messages;

        % Select only ECU1 Tx messages
        isEcu = arrayfun(@(m) isfield(m,'txNode') && strcmp(m.txNode,ecu_list(i)), msgs);
        M = msgs(isEcu);
        assert(~isempty(M), 'No messages transmitted by ECU1.');

        % GenMsgSendType normalize
        sendTypes = arrayfun(@(m) normalizeSendType(getfield_or(m,'GenMsgSendType','NoMsgSendType')), M, 'uni', true);
        isCyc   = sendTypes == "Cyclic";
        isNoMsg = sendTypes == "NoMsgSendType";

        % 3 types of arrays for All/Cyclic/NoMsgSendType
        [ids_all, hexs_all, di_all]   = buildArrays(M);
        [ids_cyc, hexs_cyc, di_cyc]   = buildArrays(M(isCyc));
        [ids_nm,  hexs_nm,  di_nm]    = buildArrays(M(isNoMsg));

        % (New) GenMsgDelayTime array (ms) for NoMsgSendType — defaults to 0 if missing
        delays_nm = getDelayTimesMs(M(isNoMsg));

        % Inject into base workspace
        assignin('base', (ecu_list(i) + "_CAN_message_ID_Array"), ids_all);
        assignin('base', (ecu_list(i) + "_naming_pack_Array"),   hexs_all);
        assignin('base', (ecu_list(i) + "_naming_DI_CellArray"), di_all);
        assignin('base', "MODEL_BASE_NAME",          modelName);

        assignin('base', (ecu_list(i) + "_Cyclic_ID_Array"),          ids_cyc);
        assignin('base', (ecu_list(i) + "_Cyclic_naming_pack_Array"), hexs_cyc);
        assignin('base', (ecu_list(i) + "_Cyclic_DI_CellArray"),      di_cyc);

        assignin('base', (ecu_list(i) + "_NoMsgSendType_ID_Array"),          ids_nm);
        assignin('base', (ecu_list(i) + "_NoMsgSendType_naming_pack_Array"), hexs_nm);
        assignin('base', (ecu_list(i) + "_NoMsgSendType_DI_CellArray"),      di_nm);
        assignin('base', (ecu_list(i) + "_NoMsgSendType_Delay_Array_ms"),    delays_nm);
    end

    % Generate model if needed...
    % modelPath = fullfile(pwd, modelName + ".slx");
end

% ----------------- Helpers -----------------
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
        ids = strings(1,0); hexs = strings(1,0); diCell = strings(1,0);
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
% Extract GenMsgDelayTime (ms) for each message; defaults to 0 if missing
    if isempty(Mnm)
        delays = zeros(1,0,'double');
        return;
    end
    raw = arrayfun(@(m) getfield_or(m, 'GenMsgDelayTime', 0), Mnm, 'uni', true);
    % Mixed numeric/string protection: convert strings to numbers, default to 0 on failure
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
    delays = reshape(delays, 1, []);
end
