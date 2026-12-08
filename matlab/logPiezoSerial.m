clear s
s = serialport("COM7", 115200);
pause(3);
flush(s);

duration = 300; % seconds
adcData = [];
time_s = [];

t0 = tic;

while toc(t0) < duration
    try
        line = readline(s);
        value = str2double(line);

        if isfinite(value)
            adcData(end+1,1) = value; %#ok<AGROW>
            time_s(end+1,1) = toc(t0); %#ok<AGROW>
        end
    catch
        % Ignore malformed serial lines.
    end
end

T = table(time_s, adcData, ...
    'VariableNames', {'Time_s','ADC_Reading'});

writetable(T, 'piezo_host_timestamped.xlsx');
