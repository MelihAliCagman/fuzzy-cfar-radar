%STARTUP Proje klasörlerini MATLAB yoluna ekler.
%   Repo kökünde "startup" komutu ile çalıştırılır. src/, fis/ ve app/
%   klasörleri (alt klasörleriyle birlikte) MATLAB yoluna eklenir.
%   Giriş ve çıkış yoktur.

projectRoot = fileparts(mfilename('fullpath'));
addpath(genpath(fullfile(projectRoot, 'src')), ...
        genpath(fullfile(projectRoot, 'fis')), ...
        genpath(fullfile(projectRoot, 'app')));
clear projectRoot
fprintf('fuzzy-cfar-radar: proje yolları eklendi.\n');
