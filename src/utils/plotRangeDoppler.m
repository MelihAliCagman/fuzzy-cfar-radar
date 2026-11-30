function plotRangeDoppler(ax, rdMap, rangeAxis, velocityAxis, opts)
%PLOTRANGEDOPPLER Range-Doppler güç haritasını çizer.
%   plotRangeDoppler(ax, rdMap, rangeAxis, velocityAxis, Name=Value)
%
%   Giriş:
%       ax           - hedef eksen (axes veya uiaxes)
%       rdMap        - [numRange x numDoppler] karmaşık harita
%       rangeAxis    - menzil ekseni [m]
%       velocityAxis - hız ekseni [m/s]
%       dynamicRange - renk ölçeğinin tepe altındaki genişliği [dB]
%   Çıkış: yok.

arguments
    ax (1,1)
    rdMap (:,:) double
    rangeAxis (:,1) double
    velocityAxis (1,:) double
    opts.dynamicRange (1,1) double {mustBePositive} = 50
end

mapDb = powerDb(rdMap);
peakDb = max(mapDb, [], 'all');
imagesc(ax, velocityAxis, rangeAxis/1e3, mapDb, ...
    [peakDb - opts.dynamicRange, peakDb]);
axis(ax, 'xy');
axis(ax, 'tight');
xlabel(ax, 'Radyal hız (m/s)  [+ yaklaşan]');
ylabel(ax, 'Menzil (km)');
cb = colorbar(ax);
cb.Label.String = 'Güç (dB, gürültü tabanı = 0 dB)';
end
