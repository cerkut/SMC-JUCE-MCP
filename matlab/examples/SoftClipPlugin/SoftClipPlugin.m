classdef SoftClipPlugin < audioPlugin
%SoftClipPlugin Audio plugin that applies soft clipping using external C code.
%   This plugin applies tanh-based wave-shaping to the input signal. The
%   Drive parameter controls how hard the signal is pushed into saturation,
%   and the Mix parameter blends between the dry and processed signals.
%
%   When running in MATLAB, the plugin uses a pure MATLAB implementation.
%   Following code generation (VST3, JUCE), it calls the C function
%   SoftClipProcess via coder.ceval.
%
%   See also SoftClipPluginLib, audioPlugin, coder.ceval.

% Copyright 2026 The MathWorks, Inc.
%#codegen

properties
    Drive (1,1) {mustBeNumeric} = 1
    Mix   (1,1) {mustBeNumeric} = 100
end

properties (Constant)
    PluginInterface = audioPluginInterface( ...
        audioPluginParameter("Drive", ...
            DisplayName="Drive", DisplayNameLocation="above", ...
            Mapping={"lin",1,20}, ...
            Style="rotaryknob", Layout=[2 1]), ...
        audioPluginParameter("Mix", ...
            DisplayName="Mix", DisplayNameLocation="above", Label="%", ...
            Mapping={"lin",0,100}, ...
            Style="rotaryknob", Layout=[2 2]), ...
        audioPluginGridLayout( ...
            RowHeight=[20 100], ...
            ColumnWidth=[100 100], ...
            Padding=[10 10 10 10]), ...
        PluginName="SoftClip", ...
        VendorName="MathWorks", ...
        VendorVersion="1.0.0", ...
        InputChannels=2, ...
        OutputChannels=2)
end

methods
    function plugin = SoftClipPlugin
        coder.extrinsic("pwd");
        srcDir = coder.const(pwd);
        if ~coder.target("MATLAB")
            coder.cinclude("softclip.h");
            coder.updateBuildInfo("addSourcePaths",srcDir);
            coder.updateBuildInfo("addIncludePaths",srcDir);
            coder.updateBuildInfo("addSourceFiles","softclip.c");
            coder.updateBuildInfo("addIncludeFiles","softclip.h");
        end
    end

    function y = process(plugin, x)
        [frameSize, numChannels] = size(x);
        y = zeros(frameSize, numChannels, "like", x);
        if coder.target("MATLAB")
            mix = plugin.Mix / 100;
            wet = tanh(plugin.Drive .* x);
            y = mix .* wet + (1 - mix) .* x;
        else
            drive = single(plugin.Drive);
            mix   = single(plugin.Mix / 100);
            for ch = 1:numChannels
                xch = single(x(:,ch));
                ych = coder.nullcopy(zeros(frameSize,1,"single"));
                coder.ceval("SoftClipProcess", ...
                    coder.rref(xch), coder.wref(ych), ...
                    int32(frameSize), drive, mix);
                y(:,ch) = ych;
            end
        end
    end

    function s = saveobj(plugin)
        s = saveobj@audioPlugin(plugin);
        s.Drive = plugin.Drive;
        s.Mix = plugin.Mix;
    end

    function plugin = reload(plugin, s)
        plugin = reload@audioPlugin(plugin, s);
        plugin.Drive = s.Drive;
        plugin.Mix = s.Mix;
    end
end

methods (Static)
    function plugin = loadobj(s)
        if isstruct(s)
            plugin = SoftClipPlugin;
            plugin = reload(plugin, s);
        end
    end
end
end
