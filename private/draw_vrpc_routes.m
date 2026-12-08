function fig = draw_vrpc_routes(xy, groups, folder, showFigure, caption)
%DRAW_VRPC_ROUTES Draw the mixed fleet with the reference figure's palette.
%   Save both formats and optionally keep the visible figure open.
if nargin < 4
    showFigure = false;
end
if nargin < 5
    caption = {};
end
blue = [3 21 196] / 255;
pink = [250 122 227] / 255;
gray = [143 144 146] / 255;
pinkFill = [243 162 227] / 255;
edge = [83 83 83] / 255;

fig = figure('Visible','off','Color','w','Units','pixels','Position',[100 100 800 620], ...
    'Name','VRP-C routes','NumberTitle','off','PaperPositionMode','auto');
position = [0.08 0.075 0.86 0.87];
if ~isempty(caption)
    position(4) = 0.79;
end
ax = axes('Parent',fig,'Position',position);
hold(ax,'on');
for i = 1:numel(groups{1})
    route = [1 groups{1}{i} 1];
    plot(ax,xy(route,1),xy(route,2),'-','Color',blue,'LineWidth',1.30);
end
for i = 1:numel(groups{2})
    route = [1 groups{2}{i}];
    plot(ax,xy(route,1),xy(route,2),'--','Color',pink,'LineWidth',1.25);
end
full = [groups{1}{:}];
part = [groups{2}{:}];
plot(ax,xy(full,1),xy(full,2),'o','LineStyle','none','MarkerSize',5.5, ...
    'MarkerFaceColor',gray,'MarkerEdgeColor',edge,'LineWidth',0.8);
plot(ax,xy(part,1),xy(part,2),'s','LineStyle','none','MarkerSize',4.1, ...
    'MarkerFaceColor',pinkFill,'MarkerEdgeColor',edge,'LineWidth',0.7);
plot(ax,xy(1,1),xy(1,2),'s','LineStyle','none','MarkerSize',5, ...
    'MarkerFaceColor',blue,'MarkerEdgeColor',edge,'LineWidth',0.75);

xspan = max(xy(:,1)) - min(xy(:,1));
yspan = max(xy(:,2)) - min(xy(:,2));
xstep = max(20, 20 * ceil(xspan/120));
ystep = max(10, 10 * ceil(yspan/100));
xrange = coveringRange(xy(:,1),xstep);
yrange = coveringRange(xy(:,2),ystep);
axis(ax,'equal');
xlim(ax,xrange);
ylim(ax,yrange);
set(ax,'XTick',xrange(1):xstep:xrange(2),'YTick',yrange(1):ystep:yrange(2), ...
    'FontName','Arial','FontSize',11,'XColor',[0.26 0.26 0.26], ...
    'YColor',[0.26 0.26 0.26],'GridColor',[0.38 0.38 0.38], ...
    'GridAlpha',0.32,'Layer','top','Box','on','LineWidth',0.8,'TickDir','in');
grid(ax,'on');
if ~isempty(caption)
    set(fig,'Name',caption{1});
    title(ax,caption,'Interpreter','none','FontName','Arial','FontSize',12);
end
drawnow;
print(fig,fullfile(folder,'routes.png'),'-dpng','-r180');
if showFigure
    set(fig,'Visible','on');
    drawnow;
end
savefig(fig,fullfile(folder,'routes.fig'));
if ~showFigure
    close(fig);
    fig = [];
end
end

function limits = coveringRange(values, step)
start = floor(min(values)/step) * step;
finish = ceil(max(values)/step) * step;
limits = [start max(start+step,finish)];
end
