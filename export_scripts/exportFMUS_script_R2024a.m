% clear all;

if ispc
    save_directory_path = '../FMUS_R2024a/';
elseif isunix
    save_directory_path = '../FMUS_linux_R2024a/';
else
    error('Platform not supported');
end

% delete([save_directory_path, '*.fmu']);

FixedStepVal = '0.001';
postfix = '_1ms';
% AppPeriodVal = 100;
% CanSpeed_bps_Val =   500000;
% CanFDSpeed_bps_Val = 5000000;
% 
% DoorOpenParam = 1;
% HeadLampParam = 2;
% FogLampParam = 3;
% TurnLeftSignalLampParam = 4;
% TurnRightSignalLampParam = 5;
% SeatBeltParam = 6;
% SideMirrorHeaterParam = 7;
% 
% SideMirrorHeater_FDbit_Param = 0;
% SideMirrorHeater_DLC_Param = 8;
Model_Name = ['ECU5_CAN' postfix];
load_system(Model_Name);
set_param(Model_Name,'FixedStep',FixedStepVal);
FixedStep_us = 1000000*str2double(get_param(Model_Name, 'FixedStep'));
% AppPeriod_ms = AppPeriodVal;
exportToFMU2CS(Model_Name,'AddIcon','off','SaveSourceCodeToFMU','on','SaveDirectory',save_directory_path);
%exportToFMU2CS('DDM','AddIcon','off','SaveDirectory',save_directory_path);
save_system;

Model_Name = ['ECU6_CAN' postfix];
load_system(Model_Name);
set_param(Model_Name,'FixedStep',FixedStepVal);
FixedStep_us = 1000000*str2double(get_param(Model_Name, 'FixedStep'));
% AppPeriod_ms = AppPeriodVal;
exportToFMU2CS(Model_Name,'AddIcon','off','SaveSourceCodeToFMU','on','SaveDirectory',save_directory_path);
%exportToFMU2CS('DDM','AddIcon','off','SaveDirectory',save_directory_path);
save_system;

Model_Name = ['ECU7_CAN' postfix];
load_system(Model_Name);
set_param(Model_Name,'FixedStep',FixedStepVal);
FixedStep_us = 1000000*str2double(get_param(Model_Name, 'FixedStep'));
% AppPeriod_ms = AppPeriodVal;
exportToFMU2CS(Model_Name,'AddIcon','off','SaveSourceCodeToFMU','on','SaveDirectory',save_directory_path);
%exportToFMU2CS('DDM','AddIcon','off','SaveDirectory',save_directory_path);
save_system;

Model_Name = ['ECU8_CAN' postfix];
load_system(Model_Name);
set_param(Model_Name,'FixedStep',FixedStepVal);
FixedStep_us = 1000000*str2double(get_param(Model_Name, 'FixedStep'));
% AppPeriod_ms = AppPeriodVal;
exportToFMU2CS(Model_Name,'AddIcon','off','SaveSourceCodeToFMU','on','SaveDirectory',save_directory_path);
%exportToFMU2CS('DDM','AddIcon','off','SaveDirectory',save_directory_path);
save_system;

delete(['./', '*.slxc']);
delete(['./', '*.autosave']);
rmdir('./slprj', 's');

disp(newline + "Export FMUs complete" + newline)