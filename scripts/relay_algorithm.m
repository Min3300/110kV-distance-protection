function y=relay_algorithm(V,I,t)
%#codegen
% Outputs: R,X,forward, rawPickup(3), exclusivePickup(3),
%          independentTrip(3), exclusiveTrip(3).
% Deterministic 1 ms sampled on-delay timers, instantaneous reset.
persistent started
if isempty(started), started=-ones(6,1); end
if t==0, started=-ones(6,1); end
reach=[15.324;22.220;426.000];
delays=[0;0.5;2.5];
d=I(1)-I(2); z=complex(1e9,1e9); forward=false;
pick=false(3,1);
if abs(d)>1e-6
    z=(V(1)-V(2))/d;
    forward=real(z*exp(-1i*70*pi/180))>0;
    for k=1:3
        zs=reach(k)*exp(1i*70*pi/180);
        pick(k)=forward && abs(z-zs/2)<=abs(zs)/2;
    end
end
region=[pick(1);pick(2)&&~pick(1);pick(3)&&~pick(2)&&~pick(1)];
inputs=[pick;region]; trips=false(6,1);
for k=1:6
    if inputs(k)
        if started(k)<0,started(k)=t;end
        trips(k)=(t-started(k)+1e-10)>=delays(mod(k-1,3)+1);
    else
        started(k)=-1;
    end
end
y=[real(z);imag(z);double(forward);double(pick);double(region);double(trips)];
end
