function model = create_model(distance_km)
% Real SPS phasor network. Build with MATLAB R2024a + Simscape Electrical.
if nargin==0, distance_km=20; end
assert(distance_km>0 && distance_km<100);
root=fileparts(fileparts(mfilename('fullpath')));
model='distance_protection_110kV';
if bdIsLoaded(model)
    assert(strcmp(get_param(model,'Dirty'),'off'),'Save your unsaved model before rebuilding.');
    close_system(model,0);
end
load_system('simulink');
new_system(model);
set_param(model,'Solver','ode23tb','MaxStep','0.005','StopTime','3.3', ...
    'ReturnWorkspaceOutputs','on','SaveTime','on','TimeSaveName','tout');
add('spspowerguiLib/powergui','powergui',[30 25 130 65]);
set_param([model '/powergui'],'SimulationMode','Phasor','frequency','50');
add('spsThreePhaseSourceLib/Three-Phase Source','Source',[40 180 120 260]);
set_param([model '/Source'],'Voltage','110e3','Frequency','50','InternalConnection','Yg', ...
    'SpecifyImpedance','on','ShortCircuitLevel','100e6','BaseVoltage','110e3','XRratio','10');
add(sprintf('spsThreePhaseVIMeasurementLib/Three-Phase\nV-I Measurement'),'A_VI',[180 170 245 270]);
set_param([model '/A_VI'],'VoltageMeasurement','phase-to-ground','CurrentMeasurement','yes', ...
    'OutputType','Complex','Vpu','off','Ipu','off');
for k=1:2
    name=sprintf('Line%d',k);
    add(sprintf('spsThreePhaseSeriesRLCBranchLib/Three-Phase\nSeries RLC Branch'),name,[320+(k-1)*250 185 410+(k-1)*250 255]);
    lengths=[distance_km 100-distance_km];
    set_param([model '/' name],'BranchType','RL','Resistance',num2str(0.145588*lengths(k),16), ...
        'Inductance',num2str(0.00127324*lengths(k),16));
end
add('spsThreePhaseFaultLib/Three-Phase Fault','Fault',[455 340 545 420]);
set_param([model '/Fault'],'FaultA','on','FaultB','on','FaultC','on','GroundFault','on', ...
    'FaultResistance','0.001','GroundResistance','0.001','SwitchTimes','[0.2 3.25]', ...
    'InitialStates','0','External','off');
add(sprintf('spsThreePhaseParallelRLCLoadLib/Three-Phase\nParallel RLC Load'),'Load',[740 185 825 265]);
set_param([model '/Load'],'Configuration','Y (grounded)','NominalVoltage','110e3', ...
    'NominalFrequency','50','ActivePower','10e6','InductivePower','3e6','CapacitivePower','0');
ph=struct(); names={'Source','A_VI','Line1','Line2','Fault','Load'};
for k=1:numel(names), ph.(names{k})=get_param([model '/' names{k}],'PortHandles'); end
for k=1:3
    wire(ph.Source.RConn(k),ph.A_VI.LConn(k));
    wire(ph.A_VI.RConn(k),ph.Line1.LConn(k));
    wire(ph.Line1.RConn(k),ph.Line2.LConn(k));
    wire(ph.Line1.RConn(k),ph.Fault.LConn(k));
    wire(ph.Line2.RConn(k),ph.Load.LConn(k));
end
add('simulink/Discrete/Zero-Order Hold','V_sample',[285 490 365 525]);
add('simulink/Discrete/Zero-Order Hold','I_sample',[285 555 365 590]);
set_param([model '/V_sample'],'SampleTime','0.001');
set_param([model '/I_sample'],'SampleTime','0.001');
add('simulink/Sources/Digital Clock','RelayClock',[285 620 365 650]);
set_param([model '/RelayClock'],'SampleTime','0.001');
add('simulink/User-Defined Functions/MATLAB Function','MhoRelay',[460 490 635 650]);
rt=sfroot; chart=rt.find('-isa','Stateflow.EMChart','Path',[model '/MhoRelay']);
assert(numel(chart)==1,'Cannot locate relay MATLAB Function chart.');
chart.Script=fileread(fullfile(root,'scripts','relay_algorithm.m'));
add('simulink/Sinks/To Workspace','RelayData',[740 540 850 580]);
set_param([model '/RelayData'],'VariableName','relay_log','SaveFormat','Timeseries');
add_line(model,'A_VI/1','V_sample/1','autorouting','on');
add_line(model,'A_VI/2','I_sample/1','autorouting','on');
add_line(model,'V_sample/1','MhoRelay/1','autorouting','on');
add_line(model,'I_sample/1','MhoRelay/2','autorouting','on');
add_line(model,'RelayClock/1','MhoRelay/3','autorouting','on');
add_line(model,'MhoRelay/1','RelayData/1','autorouting','on');
set_param(model,'Description','110 kV SPS phasor network. Relay sampling 1 ms. No breaker trip connection; report-compatible exclusive indications plus independent zone outputs.');
if ~exist(fullfile(root,'simulation'),'dir'),mkdir(fullfile(root,'simulation'));end
save_system(model,fullfile(root,'simulation',[model '.slx']));
fprintf('MODEL_SAVED: %s\n',fullfile(root,'simulation',[model '.slx']));
    function add(lib,name,pos)
        slash=strfind(lib,'/'); load_system(lib(1:slash(1)-1));
        add_block(lib,[model '/' name],'Position',pos);
    end
    function wire(a,b)
        add_line(model,a,b,'autorouting','on');
    end
end
