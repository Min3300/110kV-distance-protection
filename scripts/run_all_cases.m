function summary=run_all_cases()
root=fileparts(fileparts(mfilename('fullpath')));
for d={'results','figures'}, if ~exist(fullfile(root,d{1}),'dir'),mkdir(fullfile(root,d{1}));end,end
model=create_model(20);
cleanup=onCleanup(@()close_system(model,0)); %#ok<NASGU>
distances=[20 45 60]; expected=[0.2 0.7 2.7]; rows=zeros(3,7);
fig=figure('Visible','off','Color','w'); tl=tiledlayout(3,1);
for n=1:3
    d=distances(n);
    for k=1:2
        lens=[d 100-d];
        set_param([model '/Line' num2str(k)],'Resistance',num2str(0.145588*lens(k),16), ...
            'Inductance',num2str(0.00127324*lens(k),16));
    end
    out=sim(model); ts=out.get('relay_log'); t=ts.Time; data=squeeze(ts.Data);
    if size(data,1)~=numel(t),data=data.';end
    assert(size(data,2)==15,'Unexpected relay output shape');
    tripTimes=nan(1,3);
    for k=1:3, j=find(data(:,12+k)>0.5,1); if ~isempty(j),tripTimes(k)=t(j);end,end
    mid=t>=0.3 & t<=0.4;
    R=median(data(mid,1));X=median(data(mid,2));
    rows(n,:)=[d R X tripTimes tripTimes(n)-0.2];
    names={'time_s','R_ohm','X_ohm','forward','pickup_I','pickup_II','pickup_III', ...
        'region_I','region_II','region_III','independent_trip_I','independent_trip_II','independent_trip_III', ...
        'trip_I','trip_II','trip_III'};
    writetable(array2table([t data],'VariableNames',names),fullfile(root,'results',sprintf('fault_%dkm.csv',d)));
    save(fullfile(root,'results',sprintf('fault_%dkm.mat',d)),'out','t','data','d','tripTimes','R','X');
    nexttile(tl); stairs(t,data(:,13:15),'LineWidth',1.2); grid on; ylim([-0.1 1.2]);
    title(sprintf('%d km: trip times [%g %g %g] s',d,tripTimes)); ylabel('Trip');
    if n==1,legend('I','II','III','Location','eastoutside');end
    figRX=figure('Visible','off','Color','w'); hold on; a=linspace(0,2*pi,720);
    reaches=[15.324 22.220 426];
    for k=1:3, c=reaches(k)*exp(1i*deg2rad(70))/2; plot(real(c)+reaches(k)/2*cos(a),imag(c)+reaches(k)/2*sin(a));end
    plot(data(:,1),data(:,2),'.-'); plot(R,X,'ko','MarkerFaceColor','k');
    grid on; axis equal; xlim([-20 40]);ylim([-10 60]);xlabel('R / ohm');ylabel('X / ohm');
    title(sprintf('%d km measured impedance (zoom)',d)); legend('Zone I','Zone II','Zone III','Trajectory','Fault steady point');
    exportgraphics(figRX,fullfile(root,'figures',sprintf('RX_%dkm.png',d)),'Resolution',180);close(figRX);
    assert(isfinite(tripTimes(n)),'Expected protection zone did not trip');
    assert(abs(tripTimes(n)-expected(n))<=0.011,'Trip timing outside 11 ms tolerance');
end
xlabel(tl,'Time / s');exportgraphics(fig,fullfile(root,'figures','trip_timing.png'),'Resolution',180);close(fig);
summary=array2table(rows,'VariableNames',{'distance_km','R_ohm','X_ohm','I_time_s','II_time_s','III_time_s','delay_s'});
writetable(summary,fullfile(root,'results','summary.csv')); disp(summary);
% Leave delivered model at the default 20 km fault position.
clear cleanup; create_model(20); close_system(model,0);
end

