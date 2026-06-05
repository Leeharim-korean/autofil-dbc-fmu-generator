% FixedStepVal = '0.00001';
FixedStepVal = '0.001';
AppPeriodVal = 100;
CanSpeed_bps_Val =   500000;
CanFDSpeed_bps_Val = 5000000;

FixedStep_us = 1000000*str2double(FixedStepVal);
AppPeriod_ms = AppPeriodVal;

set_param('DDM','FixedStep',FixedStepVal);
FixedStep_us = 1000000*str2double(get_param('DDM', 'FixedStep'));
AppPeriod_ms = AppPeriodVal;
exportToFMU2CS('DDM','AddIcon','off','SaveSourceCodeToFMU','on','SaveDirectory',save_directory_path);
%exportToFMU2CS('DDM','AddIcon','off','SaveDirectory',save_directory_path);
save_system;

% set_param('BCM_CAN_ver2_1757932527', 'DefaultCustomCodeDeterministicFunctions', 'None')
% get_param('BCM_CAN_ver2_1757932527', 'DefaultCustomCodeDeterministicFunctions')