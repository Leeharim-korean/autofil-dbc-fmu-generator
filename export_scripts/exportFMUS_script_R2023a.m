clear all;

if ispc
    save_directory_path = '../FMUS_R2024a/';
elseif isunix
    save_directory_path = '../FMUS_linux_R2024a/';
else
    error('Platform not supported');
end

delete([save_directory_path, '*.fmu']);

FixedStepVal = '0.00001';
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

load_system('../SimulinkFile_slx_R2023a/DDM');
set_param('DDM','FixedStep',FixedStepVal);
FixedStep_us = 1000000*str2double(get_param('DDM', 'FixedStep'));
AppPeriod_ms = AppPeriodVal;
exportToFMU2CS('DDM','AddIcon','off','SaveSourceCodeToFMU','on','SaveDirectory',save_directory_path);
%exportToFMU2CS('DDM','AddIcon','off','SaveDirectory',save_directory_path);
save_system;

load_system('../SimulinkFile_slx_R2023a/Cluster');
set_param('Cluster','FixedStep',FixedStepVal);
FixedStep_us = 1000000*str2double(get_param('Cluster', 'FixedStep'));
AppPeriod_ms = AppPeriodVal;
exportToFMU2CS('Cluster','AddIcon','off','SaveSourceCodeToFMU','on','SaveDirectory',save_directory_path);
%exportToFMU2CS('Cluster','AddIcon','off','SaveDirectory',save_directory_path);
save_system;

load_system('../SimulinkFile_slx_R2023a/BCM');
set_param('BCM','FixedStep',FixedStepVal);
FixedStep_us = 1000000*str2double(get_param('BCM', 'FixedStep'));
AppPeriod_ms = AppPeriodVal;
exportToFMU2CS('BCM','AddIcon','off','SaveSourceCodeToFMU','on','SaveDirectory',save_directory_path);
%exportToFMU2CS('BCM','AddIcon','off','SaveDirectory',save_directory_path);
save_system;

load_system('../SimulinkFile_slx_R2023a/CAN_BUS');
set_param('CAN_BUS','FixedStep',FixedStepVal);
FixedStep_us = 1000000*str2double(get_param('CAN_BUS', 'FixedStep'));
CanSpeed_bps = CanSpeed_bps_Val;
CanFDSpeed_bps = CanFDSpeed_bps_Val;
exportToFMU2CS('CAN_BUS','AddIcon','off','SaveSourceCodeToFMU','on','SaveDirectory',save_directory_path);
%exportToFMU2CS('CAN_BUS','AddIcon','off','SaveDirectory',save_directory_path);
save_system;

load_system('../SimulinkFile_slx_R2023a/Test_Vehicle_TrashStr');
set_param('Test_Vehicle_TrashStr','FixedStep',FixedStepVal);
FixedStep_us = 1000000*str2double(get_param('Test_Vehicle_TrashStr', 'FixedStep'));
exportToFMU2CS('Test_Vehicle_TrashStr','AddIcon','off','SaveSourceCodeToFMU','on','SaveDirectory',save_directory_path);
%exportToFMU2CS('fmu_can','AddIcon','off','SaveDirectory',save_directory_path);
save_system;

if isunix
    load_system('../SimulinkFile_slx_R2023a/TP_Wrapper');
    set_param('TP_Wrapper','FixedStep',FixedStepVal);
    FixedStep_us = 1000000*str2double(get_param('TP_Wrapper', 'FixedStep'));
    exportToFMU2CS('TP_Wrapper','AddIcon','off','SaveSourceCodeToFMU','on','SaveDirectory',save_directory_path);
    %exportToFMU2CS('fmu_can','AddIcon','off','SaveDirectory',save_directory_path);
    save_system;

    load_system('../SimulinkFile_slx_R2023a/vECU_Wrapper.slx');
    set_param('vECU_Wrapper','FixedStep',FixedStepVal);
    exportToFMU2CS('vECU_Wrapper','AddIcon','off','SaveSourceCodeToFMU','on','SaveDirectory',save_directory_path);
    %exportToFMU2CS('fmu_can','AddIcon','off','SaveDirectory',save_directory_path);
    save_system;
else
    disp(newline + "In this Platform can not export XXXX_Wrapper depended on POSIX" + newline)
end

load_system('../SimulinkFile_slx_R2023a/testFMU_100msec_id_0x190');
set_param('testFMU_100msec_id_0x190','FixedStep',FixedStepVal);
FixedStep_us = 1000000*str2double(get_param('testFMU_100msec_id_0x190', 'FixedStep'));
AppPeriod_ms = AppPeriodVal;
exportToFMU2CS('testFMU_100msec_id_0x190','AddIcon','off','SaveSourceCodeToFMU','on','SaveDirectory',save_directory_path);
save_system;

load_system('../SimulinkFile_slx_R2023a/TestCAN_0x68_immed_FMU');
set_param('TestCAN_0x68_immed_FMU','FixedStep',FixedStepVal);
exportToFMU2CS('TestCAN_0x68_immed_FMU','AddIcon','off','SaveSourceCodeToFMU','on','SaveDirectory',save_directory_path);
save_system;

load_system('../SimulinkFile_slx_R2023a/TestCAN_0x68_FMU');
set_param('TestCAN_0x68_FMU','FixedStep',FixedStepVal);
exportToFMU2CS('TestCAN_0x68_FMU','AddIcon','off','SaveSourceCodeToFMU','on','SaveDirectory',save_directory_path);
save_system;

delete(['./', '*.slxc']);


disp(newline + "Export FMUs complete" + newline)