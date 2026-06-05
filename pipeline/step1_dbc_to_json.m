function step1_dbc_to_json(inFile, outFile)
% DBC -> JSON export
% Usage: step1_dbc_to_json('Project.dbc')              % Creates Project.json in the same folder
%      : step1_dbc_to_json('Project.dbc','out.json')   % Specify output filename
%
% Requires: parse_dbc.m

    if nargin < 2
        [p,n] = fileparts(inFile);
        outFile = fullfile(p, [n '.json']);
    end

    db = parse_dbc(inFile)

    % PrettyPrint option not available before MATLAB R2021a
    if verLessThan('matlab','9.10')  % 9.10 == R2021a
        jsonText = jsonencode(db);
    else
        jsonText = jsonencode(db, 'PrettyPrint', true);
    end

    % Save as UTF-8
    fid = fopen(outFile, 'w', 'n', 'UTF-8');
    assert(fid ~= -1, 'Failed to open file: %s', outFile);
    fprintf(fid, '%s', jsonText);
    fclose(fid);

    fprintf('Done: %s (%.1f KB)\n', outFile, numel(jsonText)/1024);
end
