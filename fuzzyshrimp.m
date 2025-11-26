%% Code Alpha – Fuzzy Shrimp Feeding FIS + 90-Day Simulation (VON JANSEN COMEDIA)

clear; clc; close all;

%% 1. FIS DEFINITION (Mamdani)

fis = mamfis('Name','ShrimpFeedingFIS');

% Input 1: DO (mg/L)
fis = addInput(fis,[0 10],'Name','DO');
fis = addMF(fis,'DO','trapmf',[0 0 3 4]    ,'Name','Low');
fis = addMF(fis,'DO','trimf' ,[3 5.5 8]    ,'Name','Medium');
fis = addMF(fis,'DO','trapmf',[6 7.5 10 10],'Name','High');

% Input 2: pH
fis = addInput(fis,[6.0 9.5],'Name','pH');
fis = addMF(fis,'pH','trapmf',[6.0 6.0 7.0 7.3],'Name','Acidic');
fis = addMF(fis,'pH','trimf' ,[7.0 7.8 8.4]    ,'Name','Neutral');
fis = addMF(fis,'pH','trapmf',[8.0 8.5 9.5 9.5],'Name','Alkaline');

% Input 3: Salinity (ppt)
fis = addInput(fis,[0 35],'Name','Salinity');
fis = addMF(fis,'Salinity','trapmf',[0 0 8 12]    ,'Name','Low');
fis = addMF(fis,'Salinity','trimf' ,[10 16 22]    ,'Name','Optimal');
fis = addMF(fis,'Salinity','trapmf',[20 24 35 35],'Name','High');

% Input 4: Temperature (°C)
fis = addInput(fis,[20 35],'Name','Temp');
fis = addMF(fis,'Temp','trapmf',[20 20 24 26]    ,'Name','Cold');
fis = addMF(fis,'Temp','trimf' ,[26 28 30]      ,'Name','Optimal');
fis = addMF(fis,'Temp','trapmf',[29 31 35 35]   ,'Name','Hot');

% Output: Feed Rate (% baseline)
fis = addOutput(fis,[0 100],'Name','FeedRate');
fis = addMF(fis,'FeedRate','trapmf',[0 0 20 40]      ,'Name','Low');
fis = addMF(fis,'FeedRate','trimf' ,[30 50 70]       ,'Name','Medium');
fis = addMF(fis,'FeedRate','trapmf',[60 80 100 100]  ,'Name','High');

% Rule base (conceptual 13 rules implemented as 15 lines)
ruleList = [...
    1  0  0  0  1   1   1;   % R1  Low DO -> Low
    1  0  0  3  1   1   1;   % R2  Low DO & Hot -> Low
    1  0  0  1  1   1   1;   % R3  Low DO & Cold -> Low

    2  2  2  2  3   1   1;   % R4  Med DO, all optimal -> High
    3  2  2  2  3   1   1;   % R5  High DO, all optimal -> High

    0  0  0  1  1   1   1;   % R6  Cold -> Low
    0  0  0  3  1   1   1;   % R7  Hot -> Low

    0  1  0  0  1   1   1;   % R8a Acidic -> Low
    0  3  0  0  1   1   1;   % R8b Alkaline -> Low

    0  0  1  0  1   1   1;   % R9a Low Sal -> Low
    0  0  3  0  1   1   1;   % R9b High Sal -> Low

    2  2  0  0  2   1   1;   % R10 Med DO & Neutral pH -> Medium
    2  0  2  0  2   1   1;   % R11 Med DO & Optimal Sal -> Medium
    3  2  0  0  3   1   1;   % R12 High DO & Neutral pH -> High
    3  0  2  0  3   1   1];  % R13 High DO & Optimal Sal -> High

fis = addRule(fis,ruleList);

%% 2. FIS PLOTS (Basic)

figure('Name','Input Membership Functions');
subplot(2,2,1); plotmf(fis,'input',1); title('DO'); xlabel('mg/L');
subplot(2,2,2); plotmf(fis,'input',2); title('pH'); xlabel('pH');
subplot(2,2,3); plotmf(fis,'input',3); title('Salinity'); xlabel('ppt');
subplot(2,2,4); plotmf(fis,'input',4); title('Temperature'); xlabel('°C');

figure('Name','Output Membership Functions');
plotmf(fis,'output',1); title('Feed Rate'); xlabel('% baseline');

% Example rule viewer snapshot
exampleInput = [3.5 7.8 15 30];
ruleview(fis);
fprintf('Example evalfis: DO=3.5, pH=7.8, Sal=15, Temp=30 -> %.2f %%\n', ...
    evalfis(fis,exampleInput));

% Surface: DO vs Temp (fixed pH, Sal)
doRange   = linspace(0,10,30);
tempRange = linspace(20,35,30);
[DOg,Tg]  = meshgrid(doRange,tempRange);
pH_fix = 7.8; Sal_fix = 15;
FeedSurf = zeros(size(DOg));
for r=1:size(DOg,1)
    for c=1:size(DOg,2)
        FeedSurf(r,c) = evalfis(fis,[DOg(r,c) pH_fix Sal_fix Tg(r,c)]);
    end
end
figure('Name','Feed Surface vs DO & Temp');
surf(DOg,Tg,FeedSurf); xlabel('DO'); ylabel('Temp'); zlabel('FeedRate (%)');
shading interp; colorbar; grid on;

%% 3. 90-DAY FEEDING PROGRAM SIMULATION (Just a randomized simulation for checking purposes, not the data used in paper)

days         = 90;
feedsPerDay  = 5;
N            = days*feedsPerDay;

% Baseline daily feed curve (kg/day)
F_day = linspace(1.0,2.2,days);          % simple linear increase
F_base = repmat(F_day'/feedsPerDay,1,feedsPerDay);
F_base = F_base(:);                      % per feeding event

% Synthetic water quality
rng(0);
DO   = min(max(normrnd(6.5,0.5,[N,1]),0),10);
pH   = min(max(normrnd(7.8,0.2,[N,1]),6),9.5);
Sal  = min(max(normrnd(15 ,2.0,[N,1]),0),35);
Temp = min(max(normrnd(28 ,1.0,[N,1]),20),35);

% Stress episode 1: hypoxic + hot (days 40–45)
idx1 = (40:45);
for d = idx1
    ii = (d-1)*feedsPerDay + (1:feedsPerDay);
    DO(ii)   = unifrnd(3.0,4.0,[feedsPerDay,1]);
    Temp(ii) = unifrnd(31.0,33.0,[feedsPerDay,1]);
end

% Stress episode 2: alkaline pH (days 70–75)
idx2 = (70:75);
for d = idx2
    ii = (d-1)*feedsPerDay + (1:feedsPerDay);
    pH(ii) = unifrnd(8.8,9.2,[feedsPerDay,1]);
end

% Evaluate FIS for each feeding event
inputs = [DO pH Sal Temp];
u = evalfis(fis,inputs);                 % % of baseline, 0–100
F_fuzzy = F_base .* (u/100);

% Aggregate per day
F_base_day  = reshape(F_base, feedsPerDay, days)';
F_fuzzy_day = reshape(F_fuzzy,feedsPerDay, days)';

F_base_day  = sum(F_base_day ,2);
F_fuzzy_day = sum(F_fuzzy_day,2);

% Totals
F_base_tot  = sum(F_base_day);
F_fuzzy_tot = sum(F_fuzzy_day);
fprintf('Total baseline feed: %.2f kg\n',F_base_tot);
fprintf('Total fuzzy feed:    %.2f kg (%.1f %% reduction)\n', ...
    F_fuzzy_tot, (1 - F_fuzzy_tot/F_base_tot)*100);

