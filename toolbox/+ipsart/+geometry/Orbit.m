classdef Orbit
    % ECEF samples in metres and m/s. Epochs are seconds on one time axis.
    properties (SetAccess=private)
        time
        position
        velocity
    end
    methods
        function obj = Orbit(t,p,v)
            validateattributes(t,{'double'},{'vector','real','finite'});
            validateattributes(p,{'double'},{'size',[numel(t) 3],'real','finite'});
            validateattributes(v,{'double'},{'size',size(p),'real','finite'});
            [t,idx] = sort(t(:));
            assert(numel(t)>=2 && all(diff(t)>0),'Need distinct orbit epochs.');
            obj.time = t;
            obj.position = p(idx,:);
            obj.velocity = v(idx,:);
        end

        function [pos,vel,acc] = interpolate(obj,t)
            % Cubic Hermite interpolation, analytic velocity and acceleration.
            validateattributes(t,{'double'},{'real','finite','vector',...
                '>=',obj.time(1),'<=',obj.time(end)});
            t = t(:);
            k = interp1(obj.time,(1:numel(obj.time))',t,'previous');
            k = min(k,numel(obj.time)-1);
            dt = obj.time(k+1)-obj.time(k);
            s = (t-obj.time(k))./dt;
            p = obj.position(k,:);
            v = obj.velocity(k,:);
            w = obj.velocity(k+1,:);
            d = (obj.position(k+1,:)-p)./dt;
            b = 3*d-2*v-w;
            c = v+w-2*d;
            pos = p+dt.*s.*(v+s.*(b+s.*c));
            vel = v+s.*(2*b+3*s.*c);
            acc = (2*b+6*s.*c)./dt;
        end
    end
end
