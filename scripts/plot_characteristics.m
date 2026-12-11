function plot_characteristics()
root=fileparts(fileparts(mfilename('fullpath')));D=[20 45 60];
f=figure('Visible','off','Color','w','Position',[100 100 1100 500]);tiledlayout(1,2);
for tile=1:2
 nexttile;hold on;a=linspace(0,2*pi,1000);reach=[15.324 22.220 426];
 for k=1:3,c=reach(k)*exp(1i*70*pi/180)/2;plot(real(c)+reach(k)/2*cos(a),imag(c)+reach(k)/2*sin(a),'LineWidth',1.2,'DisplayName',sprintf('Zone %d',k));end
 for n=1:3
  S=load(fullfile(root,'results',sprintf('fault_%dkm.mat',D(n))),'R','X');
  plot(S.R,S.X,'ko','MarkerFaceColor','k','HandleVisibility','off');
  if tile==2,text(S.R+0.5,S.X,sprintf('%d km',D(n)));end
 end
 grid on;axis equal;xlabel('R / ohm');ylabel('X / ohm');
 if tile==1,title('All three mho circles');legend('Location','northeast');
 else,xlim([-8 25]);ylim([-3 32]);title('Fault-region detail');end
end
exportgraphics(f,fullfile(root,'figures','RX_characteristics.png'),'Resolution',180);close(f);
end
