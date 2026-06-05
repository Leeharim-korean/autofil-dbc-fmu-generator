function db = parse_dbc(filePath)
%PARSE_DBC Robust DBC parser (multi-pass, regex-based)
%   db = parse_dbc('Project.dbc')
%
% Output "db" structure (JSON-friendly):
%   db.nodes                : 1xN cellstr
%   db.messages             : struct array with fields:
%       id, name, dlc, txNode, signals(struct array)
%   db.attributes.def       : attribute definitions (scope/type/enum)
%   db.attributes.defaults  : attribute defaults (name/value)
%   db.attributes.valuesBU  : node-level attribute values
%   db.attributes.valuesBO  : message-level attribute values
%   db.attributes.valuesSG  : signal-level attribute values
%
% Notes:
% - SG_.byteOrder: 'little'|'big'  (DBC: 1=little, 0=big)
% - SG_.isSigned : logical
% - SG_.startBitLSB: LSB-based start position for big-endian (needs verification)
% - SG_.mux.role : 'none'|'M'|'m'   (Multiplexor / Multiplexed)
%   SG_.mux.value: numeric or []    (e.g., m12 → value=12)
%
% Tested in R2018b+ (does not use readlines / based on fgetl)

    arguments
        filePath (1,1) string
    end

    %------------------------------
    % 0) Read file (all lines)
    %------------------------------
    lines = readAllLines(filePath);

    %------------------------------
    % Regex templates
    %------------------------------
    exprBU      = '^BU_\s*:?\s*(.*)$';
    exprBO      = '^BO_\s+(\d+)\s+([^\s:]+)\s*:\s*(\d+)\s+(\S+)\s*$';
    exprSG = [ ...
        '^\s*SG_\s+([^\s]+)\s*' ...                % 1: SigName
        '([mM](?:\d*)?)?\s*:\s*' ...               % 2: M/m/mNN (optional)
        '(\d+)\|(\d+)@([01])([+-])\s*' ...         % 3:Start 4:Len 5:Order 6:Sign
        '\(([^,]+),([^)]+)\)\s*' ...               % 7:Factor 8:Offset
        '\[([^|]+)\|([^\]]+)\]\s*' ...             % 9:Min 10:Max
        '"([^"]*)"' ...                            % 11:Unit (can be "")
        '(?:\s+([^;\/]+(?:,[^;\/]+)*))?' ...       % 12: RxNodes (optional)
        '\s*(?:;|//.*)?$' ];

    exprBADEF   = '^BA_DEF_\s*(?:([A-Z_]+)\s+)?\"([^\"]+)\"\s+(INT|HEX|FLOAT|STRING|ENUM)\s*(.*);$';
    exprBADEFDF = '^BA_DEF_DEF_\s+\"([^\"]+)\"\s+(.+);$';
    exprBA_BU   = '^BA_\s+\"([^\"]+)\"\s+BU_\s+([^\s]+)\s+(.+);$';
    exprBA_BO   = '^BA_\s+\"([^\"]+)\"\s+BO_\s+(\d+)\s+(.+);$';
    exprBA_SG   = '^BA_\s+\"([^\"]+)\"\s+SG_\s+(\d+)\s+([^\s]+)\s+(.+);$';

    %------------------------------
    % 1) Pass 1: Declarations (nodes / attribute definitions / defaults)
    %------------------------------
    nodes               = {};
    attrDef             = struct('scope',{},'name',{},'type',{},'enum',{},'min',{},'max',{});
    attrDefaults        = struct('name',{},'value',{});

    for i = 1:numel(lines)
        L = strtrim(lines{i});
        if isempty(L) || startsWith(L,'CM_') || startsWith(L,'VERSION')
            continue;
        end

        % BU_ (nodes)
        m = regexp(L, '^BU_\s*:?\s*(.*)$', 'tokens', 'once');
        if ~isempty(m)
            raw = strtrim(m{1});
            if ~isempty(raw); nodes = splitOnSpacesPreserving(raw); end
            continue;
        end

        % BA_DEF_ (attribute definitions)
        % Allowed: BA_DEF_ [SCOPE] "Name" TYPE [tail] ;
        % tail:
        %   - ENUM: "A","B",...
        %   - INT/HEX/FLOAT: <min> <max>
        %   - STRING: (usually none)
        m = regexp(L, '^BA_DEF_\s*(?:([A-Z_]+)\s+)?\"([^\"]+)\"\s+(INT|HEX|FLOAT|STRING|ENUM)\s*(.*?);$', 'tokens', 'once');
        if ~isempty(m)
            scop = m{1}; if isempty(scop), scop = 'GLOBAL'; end
            name = m{2};
            typ  = m{3};
            tail = '';
            if numel(m) >= 4 && ~isempty(m{4})
                tail = strtrim(m{4});  % may not exist
            end

            enumVals = {};
            vmin = []; vmax = [];

            switch typ
                case 'ENUM'
                    enumVals = parseEnumList(tail);       % "A","B",...
                case {'INT','HEX','FLOAT'}
                    [vmin, vmax] = parseMinMax(tail);     % '0 100' -> [0 100]
                case 'STRING'
                    % usually no tail
            end

            attrDef(end+1) = struct( ...
                'scope', scop, ...
                'name',  name, ...
                'type',  typ, ...
                'enum',  {enumVals}, ...
                'min',   vmin, ...
                'max',   vmax ...
            ); %#ok<AGROW>
            continue;
        end

        % BA_DEF_DEF_ (attribute defaults)
        m = regexp(L, '^BA_DEF_DEF_\s+\"([^\"]+)\"\s+(.+);$', 'tokens', 'once');
        if ~isempty(m)
            name  = m{1};
            value = parseAttributeLiteral(m{2});
            attrDefaults(end+1) = struct('name', name, 'value', value); %#ok<AGROW>
            continue;
        end
    end

    %------------------------------
    % 2) Pass 2: Messages / Signals
    %------------------------------
    sigTemplate = struct('name',{},'startBit',{},'startBitLSB',{},'bitLen',{}, ...
                         'byteOrder',{},'isSigned',{},'factor',{},'offset',{}, ...
                         'min',{},'max',{},'unit',{},'rxNodes',{},'mux',{});
    msgTemplate = struct( ...
        'id', NaN, 'name','', 'dlc',NaN, 'txNode','', ...
        'signals', sigTemplate, ...
        'GenMsgSendType', [], ...
        'GenMsgCycleTime', [], ...
        'GenMsgDelayTime', [] ...
    );
    messages = repmat(msgTemplate, 0, 1);

    i = 1;
    while i <= numel(lines)
        L = strtrim(lines{i});

        % BO_
        mb = regexp(L, exprBO, 'tokens', 'once');
        if ~isempty(mb)
            msg = msgTemplate;                 % start by copying template
            msg.id     = str2double(mb{1});
            msg.name   = mb{2};
            msg.dlc    = str2double(mb{3});
            msg.txNode = mb{4};
            msg.signals = sigTemplate;         % empty signal array
            msg.GenMsgSendType  = [];
            msg.GenMsgCycleTime = [];

            % Collect subsequent SG_ lines
            j = i + 1;
            while j <= numel(lines)
                sL = strtrim(lines{j});
                ms = regexp(sL, exprSG, 'tokens', 'once');
                if isempty(ms)
                    break;
                end

                sig.name      = ms{1};
                muxInfo       = ms{2};
                startBitMSB   = str2double(ms{3});
                bitLen        = str2double(ms{4});
                byteOrderD    = ms{5};  % '0' big, '1' little
                signCh        = ms{6};  % '+' or '-'
                factor        = str2double(ms{7});
                offset        = str2double(ms{8});
                minv          = str2double(ms{9});
                maxv          = str2double(ms{10});
                unitStr = ms{11};

                % --- Safe RxNodes parsing ---
                if numel(ms) >= 12 && ~isempty(strtrim(ms{12}))
                    rxNodes = parseRxNodes(ms{12});     % handles comma/space/semicolon/comments
                else
                    % Fallback: re-parse tail after closing quote of Unit (defense for empty Unit "" case)
                    q = strfind(sL, '"');
                    if numel(q) >= 2
                        tail = sL(q(2)+1:end);
                        tail = regexprep(tail, '^\s+', '');
                        tail = regexprep(tail, '\s*(?:;|//.*)?$', '');
                        rxNodes = parseRxNodes(tail);
                    else
                        rxNodes = {};
                    end
                end

                isLittle = strcmp(byteOrderD,'1');
                isSigned = strcmp(signCh,'-');

                if isLittle
                    startBitLSB = startBitMSB-1; % Intel: LSB-based as-is
                    byteOrder   = 'little';
                else
                    startBitLSB = calBitPos(startBitMSB, bitLen); % Motorola conversion
                    byteOrder   = 'big';
                end


                % Multiplexing information
                mux.role  = 'none';
                mux.value = [];
                if ~isempty(muxInfo)
                    if strcmpi(muxInfo,'M')
                        mux.role = 'M';
                    else
                        % 'm' or 'm12' format
                        mux.role = 'm';
                        v = regexp(muxInfo,'\d+','match','once');
                        if ~isempty(v), mux.value = str2double(v); end
                    end
                end

                sig.startBit   = startBitMSB;
                sig.startBitLSB= startBitLSB;
                sig.bitLen     = bitLen;
                sig.byteOrder  = byteOrder;
                sig.isSigned   = isSigned;
                sig.factor     = factor;
                sig.offset     = offset;
                sig.min        = minv;
                sig.max        = maxv;
                sig.unit       = unitStr;
                sig.rxNodes    = rxNodes;
                sig.mux        = mux;

                msg.signals(end+1) = sig; %#ok<AGROW>
                j = j + 1;
            end

            messages(end+1) = msg; %#ok<AGROW>
            i = j; % skip past the SG_ block and continue
            continue;
        end

        i = i + 1;
    end

    %------------------------------
    % 3) Pass 3: BA_ attribute values (node / message / signal)
    %------------------------------


    valuesBU = struct('node',{},'name',{},'value',{});
    valuesBO = struct('msgID',{},'name',{},'value',{});
    valuesSG = struct('msgID',{},'sigName',{},'name',{},'value',{});

    for i = 1:numel(lines)
        L = strtrim(lines{i});
        if isempty(L), continue; end

        % BA_ BU_
        m = regexp(L, exprBA_BU, 'tokens', 'once');
        if ~isempty(m)
            name  = m{1};
            node  = m{2};
            val   = parseAttributeLiteral(m{3});
            valuesBU(end+1) = struct('node',node,'name',name,'value',val); %#ok<AGROW>
            continue;
        end

        % BA_ BO_
        m = regexp(L, exprBA_BO, 'tokens', 'once');
        if ~isempty(m)
            name  = m{1};
            msgID = str2double(m{2});
            val   = parseAttributeLiteral(m{3});
            valuesBO(end+1) = struct('msgID',msgID,'name',name,'value',val); %#ok<AGROW>
            continue;
        end

        % BA_ SG_
        m = regexp(L, exprBA_SG, 'tokens', 'once');
        if ~isempty(m)
            name    = m{1};
            msgID   = str2double(m{2});
            sigName = m{3};
            val     = parseAttributeLiteral(m{4});
            valuesSG(end+1) = struct('msgID',msgID,'sigName',sigName,'name',name,'value',val); %#ok<AGROW>
            continue;
        end
    end

    %------------------------------
    % 4) Apply message attributes (including ENUM / defaults)
    %   GenMsgSendType is stored as ENUM label even if input is numeric (e.g., 0)
    %------------------------------

    % Message ID -> index map
    id2idx = containers.Map('KeyType','double','ValueType','double');
    for iMsg = 1:numel(messages)
        id2idx(messages(iMsg).id) = iMsg;
    end

    % ENUM list (BO_ scope first, then GLOBAL if not found)
    sendTypeEnums = getAttrEnum(attrDef, 'GenMsgSendType', lines);


    % Read defaults (BA_DEF_DEF_) and normalize to ENUM label
    defSendType  = getAttrDefault(attrDefaults, 'GenMsgSendType',  'NoMsgSendType');
    defSendType  = castToEnumString(defSendType, sendTypeEnums, 'NoMsgSendType');
    defCycleTime = getAttrDefault(attrDefaults, 'GenMsgCycleTime', []);
    defDelayTime = getAttrDefault(attrDefaults, 'GenMsgDelayTime', []);

    % First fill all messages with default values
    for iMsg = 1:numel(messages)
        messages(iMsg).GenMsgSendType  = defSendType;   % string (ENUM label)
        messages(iMsg).GenMsgCycleTime = defCycleTime;  % number or []
        messages(iMsg).GenMsgDelayTime = defDelayTime;  % number or []
    end

    % Override with BA_ message-level values
    for k = 1:numel(valuesBO)
        name  = valuesBO(k).name;
        msgID = valuesBO(k).msgID;
        val   = valuesBO(k).value;

        if ~isKey(id2idx, msgID), continue; end
        iMsg = id2idx(msgID);

        switch name
            case 'GenMsgSendType'
                % numeric/numeric string (e.g., '0') -> 0-based index -> label
                messages(iMsg).GenMsgSendType = castToEnumString(val, sendTypeEnums, defSendType);

            case 'GenMsgCycleTime'
                messages(iMsg).GenMsgCycleTime = val;

            case 'GenMsgDelayTime'
                messages(iMsg).GenMsgDelayTime = val;
        end
    end


    %------------------------------
    % Sort messages/signals (msgID ascending, signal order preserved)
    %------------------------------
    if ~isempty(messages)
        [~,ord] = sort([messages.id],'ascend');
        messages = messages(ord);
    end

    %------------------------------
    % Assemble result
    %------------------------------
    db = struct();
    db.nodes = nodes;
    db.messages = messages;
    db.attributes = struct( ...
        'def',       attrDef, ...
        'defaults',  attrDefaults, ...
        'valuesBU',  valuesBU, ...
        'valuesBO',  valuesBO, ...
        'valuesSG',  valuesSG);

end

%======================================================================
% Helper functions (local functions defined below in this file)
%======================================================================

function lines = readAllLines(fp)
    fid = fopen(fp,'r','n','UTF-8');
    assert(fid~=-1, 'Cannot open file: %s', fp);
    c = onCleanup(@() fclose(fid));
    lines = {};
    while true
        t = fgetl(fid);
        if ~ischar(t), break; end
        lines{end+1} = t; %#ok<AGROW>
    end
end

function out = splitOnSpacesPreserving(s)
% "A  B C" -> {'A','B','C'} (ignores consecutive spaces)
    tok = regexp(s, '\s+', 'split');
    tok = tok(~cellfun(@isempty,tok));
    out = tok;
end

function out = splitCSV(s)
% 'ECU1,ECU2 , ECU3' -> {'ECU1','ECU2','ECU3'}
    s = strtrim(s);
    % Some implementations append a semicolon at the end of SG_ lines; guard against it
    if endsWith(s,';'), s = s(1:end-1); end
    out = regexp(s, '\s*,\s*', 'split');
end


function enumVals = parseEnumList(rest)
% '"A","B","C"' or '"A", "B" , "C"' -> {'A','B','C'}
    enumVals = {};
    if isempty(rest), return; end
    rest = strtrim(rest);
    if startsWith(rest,'(') && endsWith(rest,')')
        rest = rest(2:end-1); % remove ( ... ) (some authoring tool cases)
    end
    qt = regexp(rest, '"([^"]*)"', 'tokens');
    if ~isempty(qt)
        enumVals = cellfun(@(x) x{1}, qt, 'UniformOutput', false);
    else
        % If no quotes, try comma-separated split
        enumVals = regexp(rest, '\s*,\s*', 'split');
    end
end


function v = parseAttributeLiteral(raw)
% DBC BA_ value parser: STRING / FLOAT / INT / HEX / ENUM(string)
%   Input: may contain spaces/semicolons
%   Output: number or char (string)
    s = strtrim(raw);
    if endsWith(s,';'), s = s(1:end-1); end
    s = strtrim(s);

    % String?
    if ~isempty(s) && s(1) == '"'
        % Extract "..."
        m = regexp(s, '^\"([^\"]*)\"$', 'tokens', 'once');
        if ~isempty(m)
            v = m{1};
            return;
        end
    end

    % Hexadecimal?
    if startsWith(s,'0x','IgnoreCase',true)
        v = hex2dec(s(3:end));
        return;
    end

    % Number (FLOAT/INT)?
    num = str2double(s);
    if ~isnan(num)
        v = num;
        return;
    end

    % Could be an ENUM label without quotes -> treat as string
    v = s;
end

function lsbStart = calBitPos(msbStart, bitLen)
% DBC Motorola(big-endian) MSB-index -> LSB-start index (heuristic)
% Note: DBC endian/bit numbering schemes (byte boundaries/expansion order)
%       vary between tools, so verify with actual data.
%
% Generally assumes DBC big-endian numbers bits as bit7..bit0 (MSB->LSB) within a byte.
% Here we use a widely-used approximation formula.
%
% Reference implementation:
%   byte        = floor(msbStart/8);
%   bitInByteMSB= mod(msbStart, 8);         % 0..7 (MSB-based)
%   lsbStart    = (byte*8) + (7 - bitInByteMSB) - (bitLen - 1);

    byte         = floor(msbStart / 8);
    bitInByteMSB = mod(msbStart, 8);
    lsbStart     = (byte*8) + (7 - bitInByteMSB) - (bitLen - 1);

    % Some datasets require additional correction for cases crossing byte boundaries.
    % If needed, uncomment the following to correct for byte roll-over.
    %
    %if floor(lsbStart/8) ~= floor(msbStart/8)
    %     msbStart = msbStart + 8;
    %     byte     = floor(msbStart/8);
    %     bitInByteMSB = mod(msbStart,8);
    %     lsbStart = (byte*8) + (7 - bitInByteMSB) - (bitLen - 1);
    %end
end

function nodes = parseRxNodes(raw)
    if isempty(raw); nodes = {}; return; end
    s = strtrim(raw);
    s = regexprep(s, '//.*$', '');   % remove single-line comment
    s = regexprep(s, ';$', '');      % remove trailing semicolon
    s = regexprep(s, '/\*.*?\*/', ''); % remove block comment
    if contains(s, ',')
        parts = regexp(s, '\s*,\s*', 'split');
    else
        parts = regexp(s, '\s+', 'split');
    end
    parts = parts(~cellfun(@isempty, parts));
    parts = cellfun(@(x) regexp(x, '^[A-Za-z_]\w*', 'match', 'once'), parts, 'uni', 0);
    parts = parts(~cellfun(@isempty, parts));
    nodes = parts;
end

function vals = getAttrEnum(attrDef, name, lines)
% Find and return the ENUM list for the given name from attrDef.
%  - BO_ scope takes priority; if not found, any scope (GLOBAL/SG_/BU_) is allowed
%  - If still not found, directly scan raw lines for BA_DEF_ ... ENUM ... (fallback)
    vals = {};

    % 1) BO_ scope first
    if ~isempty(attrDef)
        names  = strtrim(string({attrDef.name}));
        scopes = string({attrDef.scope});
        types  = string({attrDef.type});
        isName = names == string(name);
        % BO_ priority
        idx = find(isName & (scopes == "BO_") & (types == "ENUM"), 1, "first");
        if ~isempty(idx)
            vals = attrDef(idx).enum;
        else
            % Any scope, ENUM first
            idx = find(isName & (types == "ENUM"), 1, "first");
            if ~isempty(idx)
                vals = attrDef(idx).enum;
            end
        end
    end

    % 2) Fallback: directly scan raw lines
    if isempty(vals) && nargin >= 3 && ~isempty(lines)
        pat = ['^BA_DEF_\s*(?:[A-Z_]+\s+)?\"' , regexptranslate('escape',name) , '\"\s+ENUM\s*(.*);$'];
        for i = 1:numel(lines)
            L = strtrim(lines{i});
            m = regexp(L, pat, 'tokens', 'once');
            if ~isempty(m)
                vals = parseEnumList(strtrim(m{1}));
                if ~isempty(vals), break; end
            end
        end
    end

    % 3) Final cleanup: prevent cell-of-cell
    if ~isempty(vals) && iscell(vals) && numel(vals)==1 && iscell(vals{1})
        vals = vals{1};
    end
end


function [vmin, vmax] = parseMinMax(tail)
    vmin = []; vmax = [];
    if isempty(tail), return; end
    tok = regexp(strtrim(tail), '([-+]?\d*\.?\d+(?:[eE][-+]?\d+)?)\s+([-+]?\d*\.?\d+(?:[eE][-+]?\d+)?)', 'tokens', 'once');
    if ~isempty(tok)
        vmin = str2double(tok{1});
        vmax = str2double(tok{2});
    end
end

function v = getAttrDefault(attrDefaults, name, fallback)
% Find BA_DEF_DEF_ default value. Returns fallback if not found.
    v = [];
    if ~isempty(attrDefaults)
        idx = find(strcmp({attrDefaults.name}, name), 1, 'first');
        if ~isempty(idx), v = attrDefaults(idx).value; end
    end
    if isempty(v)
        if nargin >= 3, v = fallback; else, v = []; end
    end
end

function v = castToEnumString(val, allowed, fallback)
% - Numeric strings ('0') are also converted to numbers -> 0-based index -> label
% - If numeric, apply 0-based indexing
% - If string, check against allowed list; otherwise use fallback
    if nargin < 3, fallback = ''; end

    % Numeric string -> number
    if isstring(val), val = char(val); end
    if ischar(val)
        if ~isempty(regexp(val, '^\s*-?\d+(\.\d+)?\s*$', 'once'))
            val = str2double(val);   % '0' -> 0
        end
    end

    % Branch
    if isnumeric(val) && isscalar(val) && ~isempty(allowed)
        idx = round(val) + 1;        % 0-based -> 1-based
        if idx>=1 && idx<=numel(allowed)
            v = allowed{idx};
        else
            v = fallback;
        end
    elseif ischar(val)
        v = val;
        if ~isempty(allowed) && ~any(strcmp(v, allowed))
            v = fallback;
        end
    else
        v = char(string(val));
        if ~isempty(allowed) && ~any(strcmp(v, allowed))
            v = fallback;
        end
    end
end