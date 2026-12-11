function verify_model()
root=fileparts(fileparts(mfilename('fullpath')));
D=[20 45 60]; lines=strings(0,1);
for n=1:3
    S=load(fullfile(root,'results',sprintf('fault_%dkm.mat',D(n))));
    x=S.data; t=S.t;
    assert(~any(any(x(t<0.2,10:15)>0.5)),'Pre-fault operation');
    assert(~any(any(x(t>3.252,10:15)>0.5)),'Failure to reset');
    assert(all(sum(x(:,7:9),2)<=1),'Exclusive regions overlap');
    assert(all(x(:,4)<=x(:,5) & x(:,5)<=x(:,6)),'Nested circles violated');
    assert(abs(S.R-(0.145588*D(n)+0.001))<0.01,'R mismatch');
    assert(abs(S.X-2*pi*50*0.00127324*D(n))<0.01,'X mismatch');
    for k=n:3
        i=find(x(:,9+k)>0.5,1); p=find(x(:,3+k)>0.5,1);
        delay=[0 0.5 2.5];
        assert(~isempty(i)&&abs(t(i)-t(p)-delay(k))<1e-8,'Independent timer error');
    end
    lines(end+1)=sprintf('%d km: no pre-fault trip; reset passed; exclusive/nested zones passed; R/X and independent delays passed.',D(n));
end
model='distance_protection_110kV';load_system(fullfile(root,'simulation',[model '.slx']));
% 60 km refinement uses SimulationInput, leaving saved default model intact.
in=Simulink.SimulationInput(model);
in=in.setBlockParameter([model '/Line1'],'Resistance',num2str(0.145588*60,16));
in=in.setBlockParameter([model '/Line1'],'Inductance',num2str(0.00127324*60,16));
in=in.setBlockParameter([model '/Line2'],'Resistance',num2str(0.145588*40,16));
in=in.setBlockParameter([model '/Line2'],'Inductance',num2str(0.00127324*40,16));
for b={'V_sample','I_sample','RelayClock'}
    in=in.setBlockParameter([model '/' b{1}],'SampleTime','0.0005');
end
in=in.setModelParameter('MaxStep','0.001');
out=sim(in); ts=out.get('relay_log'); data=squeeze(ts.Data); t=ts.Time;
if size(data,1)~=numel(t),data=data.';end
i=find(data(:,15)>0.5,1); refinedTime=t(i);
fprintf('REFINED_TIME=%.9f\n',refinedTime); writematrix([t data],fullfile(root,'results','refinement_60km.csv'));
assert(~isempty(refinedTime)&&abs(refinedTime-2.7)<=0.0011,'Refinement timing failed');
save(fullfile(root,'results','refinement_60km.mat'),'out','refinedTime');
lines(end+1)=sprintf('60 km refinement: relay sample 0.0005 s, max solver step 0.001 s; III trip=%.7f s.',refinedTime);
fid=fopen(fullfile(root,'results','validation.txt'),'w');fprintf(fid,'%s\n',lines);fclose(fid);disp(lines);
open_system(model);set_param(model,'ZoomFactor','FitSystem');
print(['-s' model],'-dpng','-r150',fullfile(root,'figures','simulink_model.png'));
plot_characteristics;
close_system(model,0);
end

