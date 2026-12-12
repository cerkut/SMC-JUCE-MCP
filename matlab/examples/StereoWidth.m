classdef StereoWidth < audioPlugin
    properties
        Width = 1;
    end
    properties (Constant)
        PluginInterface = audioPluginInterface( ...
            audioPluginParameter('Width', ...
                'Mapping',{'pow',2,0,4}));
    end
    methods
        function out = process(plugin,in)
            x = [in(:,1) + in(:,2), in(:,1) - in(:,2)];
            y = [x(:,1), x(:,2)*plugin.Width];
            out = [(y(:,1) + y(:,2))/2, (y(:,1) - y(:,2))/2];
        end
    end
end
