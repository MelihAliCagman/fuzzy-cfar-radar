%STARTUP Proje klasörlerini MATLAB yoluna ekler.
%   Repo kökünde "startup" komutu ile çalıştırılır. src/, fis/, app/ ve
%   experiments/ klasörleri (alt klasörleriyle) MATLAB yoluna eklenir.
%   Giriş ve çıkış yoktur.

projectRoot = fileparts(mfilename('fullpath'));
addpath(genpath(fullfile(projectRoot, 'src')), ...
        genpath(fullfile(projectRoot, 'fis')), ...
        genpath(fullfile(projectRoot, 'app')), ...
        fullfile(projectRoot, 'experiments'));
clear projectRoot
fprintf('fuzzy-cfar-radar: proje yolları eklendi.\n');
