function master_pipeline(varargin)
% master_pipeline.m
%
% Unified execution script (FIL Node Auto Generator)
%
% Three-stage pipeline:
%   Step 1: DBC -> JSON conversion
%   Step 2: JSON -> workspace variable construction
%   Step 3: Simulink FIL Node model auto-generation
%
% Usage:
%   master_pipeline()                    -> Run full pipeline
%   master_pipeline('step', 1)           -> DBC -> JSON only
%   master_pipeline('step', 2)           -> JSON -> workspace only
%   master_pipeline('step', 3)           -> Simulink model generation only
%   master_pipeline('dbc', 'my.dbc')     -> Specify DBC file
%   master_pipeline('FixedStep_us', 100) -> Specify simulation step size

%% ---------------- path setup ----------------
thisDir = fileparts(mfilename('fullpath'));
addpath(fullfile(thisDir, 'pipeline'));

%% ---------------- argument parsing ----------------
p = inputParser;
addParameter(p, 'step', 0);
addParameter(p, 'dbc', fullfile(thisDir, 'input', 'dbc', 'Project_for_paper_none_dem.dbc'));
addParameter(p, 'json', fullfile(thisDir, 'output', 'json', 'out.json'));
addParameter(p, 'FixedStep_us', 500);
parse(p, varargin{:});

STEP = p.Results.step;
DBC_FILE  = p.Results.dbc;
JSON_FILE = p.Results.json;
FixedStep_us = p.Results.FixedStep_us;

assignin('base', 'FixedStep_us', FixedStep_us);

fprintf("\n==== FIL Node Build Pipeline Start ====\n");
fprintf("DBC   = %s\n", DBC_FILE);
fprintf("JSON  = %s\n", JSON_FILE);
fprintf("Step  = %d (0=ALL)\n", STEP);

%% ---------------- STEP 1: DBC -> JSON ----------------
if STEP == 0 || STEP == 1
    fprintf("\n[STEP1] DBC -> JSON conversion\n");
    step1_dbc_to_json(DBC_FILE, JSON_FILE);
end

%% ---------------- STEP 2: JSON -> workspace variables ----------------
if STEP == 0 || STEP == 2
    fprintf("\n[STEP2] JSON -> workspace variable construction\n");
    step2_json_to_workspace_can_arrays(JSON_FILE);
end

%% ---------------- STEP 3: Simulink FIL Node auto-generation ----------------
if STEP == 0 || STEP == 3
    fprintf("\n[STEP3] Simulink FIL Node generation\n");
    step3_workspace_to_FILNode_generate();
end

fprintf("\n==== Pipeline completed ====\n");
end
