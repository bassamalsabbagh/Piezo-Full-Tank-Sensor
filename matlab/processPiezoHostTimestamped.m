function R = processPiezoHostTimestamped(file)

    T = readtable(file);
    tHost = double(T.Time_s);
    x = double(T.ADC_Reading);

    % Remove invalid samples and duplicate host timestamps.
    good = isfinite(tHost) & isfinite(x);
    tHost = tHost(good);
    x = x(good);

    [tHost, idx] = unique(tHost, 'stable');
    x = x(idx);

    % Uniform offline analysis grid.
    fsGrid = 500;
    tGrid = (tHost(1):1/fsGrid:tHost(end))';
    xGrid = interp1(tHost, x, tGrid, 'linear');

    good = isfinite(xGrid);
    tGrid = tGrid(good);
    xGrid = xGrid(good);

    baseline = median(xGrid(tGrid <= tGrid(1)+1.5), 'omitnan');
    ac = xGrid - baseline;

    % Numerical filter settings on the analysis grid.
    [b,a] = butter(4, [3 200]/(fsGrid/2), 'bandpass');
    xf = filtfilt(b,a,ac);

    % 0.5 s RMS window, 0.1 s update.
    Nw = round(0.5*fsGrid);
    step = round(0.1*fsGrid);
    starts = 1:step:(length(xf)-Nw+1);

    rmsTime = zeros(length(starts),1);
    rmsVal = zeros(length(starts),1);

    for k = 1:length(starts)
        ind = starts(k):(starts(k)+Nw-1);
        rmsTime(k) = mean(tGrid(ind));
        rmsVal(k) = sqrt(mean(xf(ind).^2));
    end

    threshold = 2.712;
    below = rmsVal < threshold;

    tDetected = NaN;
    for k = 1:(length(below)-2)
        if rmsTime(k) >= 20 && all(below(k:k+2))
            tDetected = rmsTime(k);
            break
        end
    end

    R.tHost = tHost;
    R.tGrid = tGrid;
    R.filteredADC = xf;
    R.rmsTime = rmsTime;
    R.rms = rmsVal;
    R.tDetected = tDetected;
end
