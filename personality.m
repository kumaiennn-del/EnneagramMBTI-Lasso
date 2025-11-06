% 路径定义
save_path = 'F:\Users\Kumaien\Documents\MATLAB\毕业论文';
% 读取CSV文件
data = readtable('personality_data.csv');
% 计算MBTI和九型人格的投票比例
data.MBTI_ratio = data.MBTIvote ./ data.MBTItotalvote;
data.Ennea_ratio = data.enneagramvote ./ data.enneagramtotalvote;
% 生成完整的ID参考表
full_ids = (1:1000)';
id_table = table(full_ids, 'VariableNames', {'ID'});
% 先聚合重复的MBTI类型（同ID同MBTItype时求和）
mbti_agg = varfun(@sum, data(:, {'ID', 'MBTItype', 'MBTI_ratio'}), ...
    'GroupingVariables', {'ID', 'MBTItype'});
% 转换宽格式
mbti_wide = unstack(mbti_agg(:, {'ID', 'MBTItype', 'sum_MBTI_ratio'}), ...
    'sum_MBTI_ratio', 'MBTItype');
mbti_types = mbti_wide.Properties.VariableNames(2:end);
% 合并完整ID表（左外连接）
mbti_wide = outerjoin(id_table, mbti_wide, 'Keys', 'ID', 'MergeKeys', true);
mbti_wide = fillmissing(mbti_wide, 'constant', 0);
% 先聚合重复的Enneagram类型
ennea_agg = varfun(@sum, data(:, {'ID', 'enneagram', 'Ennea_ratio'}), ...
    'GroupingVariables', {'ID', 'enneagram'});
% 转换宽格式
ennea_wide = unstack(ennea_agg(:, {'ID', 'enneagram', 'sum_Ennea_ratio'}), ...
    'sum_Ennea_ratio', 'enneagram');
ennea_types = ennea_wide.Properties.VariableNames(2:end); 
ennea_types = cellfun(@(s) erase(s,'x'), ennea_types, 'UniformOutput', false);
% 合并完整ID表（左外连接）
ennea_wide = outerjoin(id_table, ennea_wide, 'Keys', 'ID', 'MergeKeys', true);
ennea_wide = fillmissing(ennea_wide, 'constant', 0);
% 提取特征和目标矩阵
X = mbti_wide{:, 2:end};  % 第一列是ID
Y = ennea_wide{:, 2:end};
% 拆分训练集和测试集
rng(42);
train_ratio = 0.8;
n_samples = size(X, 1);
n_train = round(n_samples * train_ratio);
idx_rand = randperm(n_samples);
train_idx = idx_rand(1:n_train);
test_idx = idx_rand(n_train+1:end);
X_train = X(train_idx, :);
X_test = X(test_idx, :);
Y_train = Y(train_idx, :);
Y_test = Y(test_idx, :);
% Lasso回归模型训练
results = struct();
for i = 1:length(ennea_types)
    ennea = ennea_types{i};
    y_train = Y_train(:, i);
    % 跳过无效目标
    if all(y_train == 0) || var(y_train) < 1e-6
        fprintf('跳过九型人格类型: %s（数据无效）\n', ennea);
        continue;
    end    
    % Lasso交叉验证选择Lambda
    [B, FitInfo] = lasso(X_train, y_train, 'CV', 5, 'Standardize', true);
    % X代表自变量（特征矩阵）：MBTI投票比例
    % Y代表因变量（目标变量）：某种九型人格的投票比例
    % CV代表n折交叉验证
    % B代表得到的正则化系数λ矩阵
    % 选择最佳Lambda（最小MSE）
    idx_best = FitInfo.IndexMinMSE;
    coef = B(:, idx_best);
    intercept = FitInfo.Intercept(idx_best);
    % λ最小截距（n个系数）    
    % 保存非零系数
    non_zero = coef ~= 0;
    if any(non_zero)
        mbti_rel = mbti_types(non_zero);
        coef_rel = coef(non_zero);
    else
        mbti_rel = {};
        coef_rel = [];
    end    
    % 存储结果
    results(i).Enneagram = ennea;
    results(i).Coefficients = coef_rel;
    results(i).MBTI = mbti_rel;
    results(i).Intercept = intercept;
    results(i).MSE = FitInfo.MSE(idx_best);
    results(i).B = B;
    results(i).Lambda = FitInfo.Lambda;
    results(i).idx_best = idx_best;
end
% 输出结果
fprintf('\n=== 相关性分析结果 ===\n');
for i = 1:length(results)
    if isempty(results(i).MBTI)
        fprintf('九型人格: %s \t 无显著相关的MBTI类型\n', results(i).Enneagram);
    else
        fprintf('九型人格: %s \t 相关MBTI类型及系数:\n', results(i).Enneagram);
        for j = 1:length(results(i).MBTI)
            fprintf('\t %s: %.3f\n', results(i).MBTI{j}, results(i).Coefficients(j));
        end
    end
end
% 定义对比模型列表
models = {'Standard Lasso', 'PLS-Lasso-v2', 'D-Lasso'};
n_models = length(models);
% 初始化结果存储结构
model_results = struct();
% 遍历所有九型人格类型进行多模型对比
for i = 1:length(ennea_types)
    ennea = ennea_types{i};
    y_train = Y_train(:, i);
    y_test = Y_test(:, i);    
    if all(y_train == 0) || var(y_train) < 1e-6
        continue;
    end   
    fprintf('\n=== 正在分析九型人格: %s ===\n', ennea);   
    % 标准Lasso模型
    [B_lasso, FitInfo] = lasso(X_train, y_train, 'CV', 5, 'Standardize', true);
    idx_best = FitInfo.IndexMinMSE;
    pred_lasso = X_test * B_lasso(:, idx_best) + FitInfo.Intercept(idx_best);
    mse_lasso = mean((y_test - pred_lasso).^2);
    % PLS-Lasso-v2模型（偏最小二乘融合Lasso）
    [~,~,~,~,beta_pls] = plsregress(X_train, y_train, 10); % 先提取PLS权重
    X_train_pls = X_train * beta_pls(2:end, :);            % 投影到潜变量空间
    [B_pls, FitInfo_pls] = lasso(X_train_pls, y_train, 'CV', 5);
    idx_pls = FitInfo_pls.IndexMinMSE;
    pred_pls = X_test * beta_pls(2:end, :) * B_pls(:, idx_pls) + FitInfo_pls.Intercept(idx_pls);
    mse_pls = mean((y_test - pred_pls).^2);
    % D-Lasso模型（诊断增强型Lasso）
    % 第一阶段：异常值检测
    [B_init, ~] = lasso(X_train, y_train, 'Lambda', FitInfo.Lambda(idx_best)*2);
    residuals = y_train - X_train*B_init - FitInfo.Intercept(idx_best);
    outlier_idx = abs(residuals) > 2*std(residuals); % 2σ阈值    
    % 第二阶段：清洁数据集训练
    [B_dlasso, FitInfo_dlasso] = lasso(X_train(~outlier_idx,:), y_train(~outlier_idx),...
        'CV', 5, 'Standardize', true);
    idx_dlasso = FitInfo_dlasso.IndexMinMSE;
    pred_dlasso = X_test * B_dlasso(:, idx_dlasso) + FitInfo_dlasso.Intercept(idx_dlasso);
    mse_dlasso = mean((y_test - pred_dlasso).^2);    
    % 存储结果
    model_results(i).Enneagram = ennea;
    model_results(i).MSE = [mse_lasso, mse_pls, mse_dlasso];
    model_results(i).NonZeroCoeffs = [sum(B_lasso(:, idx_best)~=0),...
                                     sum(B_pls(:, idx_pls)~=0),...
                                     sum(B_dlasso(:, idx_dlasso)~=0)];
end
% 鲁棒性可视化对比
valid_results = find(~cellfun(@isempty, {model_results.Enneagram}));
mse_matrix = vertcat(model_results(valid_results).MSE);
nz_matrix = vertcat(model_results(valid_results).NonZeroCoeffs);
ennea_labels = {model_results(valid_results).Enneagram};
% 绘制MSE对比图
figure('Position', [100 100 1200 600])
subplot(1,2,1)
h = bar(mse_matrix);
set(gca, 'XTickLabel', ennea_labels, 'XTickLabelRotation', 45)
ylabel('测试集MSE')
title('不同模型预测误差对比')
legend(models, 'Location', 'northoutside')
grid on
% 绘制特征稀疏性对比
subplot(1,2,2)
boxplot(nz_matrix, 'Labels', models)
ylabel('非零特征数量')
title('模型稀疏性对比')
set(gca, 'YGrid', 'on')
% 保存图像
saveas(gcf, fullfile(save_path, 'Model_Robustness_Comparison.png'))
% 输出关键指标
fprintf('\n=== 模型鲁棒性指标汇总 ===\n');
fprintf('%-12s%-15s%-15s%-15s\n', '九型人格', 'Standard MSE', 'PLS-Lasso MSE', 'D-Lasso MSE');
for i = 1:length(valid_results)
    idx = valid_results(i);
    fprintf('%-12s%-15.4f%-15.4f%-15.4f\n',...
        model_results(idx).Enneagram,...
        model_results(idx).MSE(1),...
        model_results(idx).MSE(2),...
        model_results(idx).MSE(3));
end
% 创建热力图（所有九型人格与MBTI的相关性）
ennea_list = {results.Enneagram};
mbti_list = mbti_types;
corr_matrix = zeros(length(ennea_list), length(mbti_list));
for i = 1:length(results)
    if ~isempty(results(i).MBTI)
        [~, idx] = ismember(results(i).MBTI, mbti_list);
        corr_matrix(i, idx) = results(i).Coefficients;
    end
end
% 绘制热力图
figure('Position', [100 100 1200 800])
h = heatmap(mbti_list, ennea_list, corr_matrix);
h.Title = 'MBTI与九型人格相关性热力图';
h.XLabel = 'MBTI类型';
h.YLabel = '九型人格类型';
h.ColorScaling = 'scaled'; 
h.Colormap = parula; 
h.ColorLimits = [-max(abs(corr_matrix(:))) max(abs(corr_matrix(:)))]; 
h.FontSize = 10;
% 保存图片
saveas(gcf, fullfile(save_path, 'MBTI_Enneagram_Correlation_Heatmap.png')) 
% 初始化参数
valid_results = [];  
% 预筛选有效结果
for i = 1:length(results)
    if ~isempty(results(i).Enneagram) && ~isempty(results(i).B)
        valid_results(end+1) = i;
    end
end
total_plots = length(valid_results);
rows = ceil(total_plots / 3); 
fig = figure('Position', [100 100 1800, 600*rows], 'Color', 'w'); 
tiledlayout(rows, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
for plot_idx = 1:total_plots
    i = valid_results(plot_idx);
    nexttile;  
    ennea_name = results(i).Enneagram;
    lambda_seq = results(i).Lambda;
    B_matrix = results(i).B;
    idx_best = results(i).idx_best;
    hLines = plot(log10(lambda_seq), B_matrix', 'LineWidth', 1);
    hold on;
    best_log_lambda = log10(lambda_seq(idx_best));
    ylim_current = ylim;
    line([best_log_lambda, best_log_lambda], ylim_current,...
        'LineStyle', '--', 'Color', [0.5 0.5 0.5], 'LineWidth', 1.2);
    text(best_log_lambda, ylim_current(2)*0.92,... 
        sprintf('λ=10^{%.1f}', best_log_lambda),...
        'FontSize', 8, 'BackgroundColor', 'white');
    title(sprintf('%s型', ennea_name), 'FontSize', 10, 'FontWeight', 'bold');
    xlabel('', 'FontSize', 8);
    ylabel('系数', 'FontSize', 8);
    grid on;
    if plot_idx > total_plots - 3
        xlabel('log(λ)', 'FontSize', 8);
    end
end
last_tile = nexttile(total_plots); 
lgd = legend(last_tile, hLines, mbti_types,...
    'Orientation', 'vertical',...
    'Position', [0.93 0.3 0.05 0.4],... 
    'FontSize', 7,...
    'NumColumns', 1);
lgd.Title.String = 'MBTI类型';
lgd.Title.FontSize = 4;
% 保存整体图片
saveas(fig, fullfile(save_path, 'All_Lasso_Paths.png'));
close(fig);
% 预筛选有效结果
valid_bar_results = [];
for i = 1:length(results)
    if ~isempty(results(i).Coefficients) && ~isempty(results(i).MBTI)
        valid_bar_results(end+1) = i;
    end
end
total_bars = length(valid_bar_results);
rows = ceil(total_bars / 3);  
fig = figure('Position', [100 100 1800, 500*rows], 'Color', 'w'); 
tiledlayout(rows, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
bar_color = [0.2 0.4 0.6];  
label_fontsize = 7; 
title_fontsize = 9; 
bar_width = 0.6;     
for plot_idx = 1:total_bars
    i = valid_bar_results(plot_idx);
    nexttile;
    ennea_name = results(i).Enneagram;
    coef_values = results(i).Coefficients;
    mbti_names = results(i).MBTI;
    % 排序处理
    [sorted_coef, sort_idx] = sort(coef_values, 'descend');
    sorted_mbti = mbti_names(sort_idx);
    % 绘制水平条形图
    bh = barh(sorted_coef, 'FaceColor', bar_color, 'EdgeColor', 'none');
    % 设置坐标轴
    set(gca, 'YTick', 1:length(sorted_coef),...
             'YTickLabel', sorted_mbti,...
             'YDir', 'reverse',...
             'FontSize', label_fontsize,...
             'TickLength', [0 0]);
    title(sprintf('%s型', ennea_name), 'FontSize', title_fontsize, 'FontWeight','bold');
    xlabel('回归系数', 'FontSize', label_fontsize);
    grid on;
    xlim([0 max(sorted_coef)*1.2]);
    set(gca, 'XColor', [0.3 0.3 0.3], 'YColor', [0.3 0.3 0.3])
end
if mod(total_bars,3) ~= 0
    for k = (total_bars+1):(rows*3)
        nexttile(k);
        axis off
    end
end
sgtitle('九型人格类型关联MBTI系数分布', 'FontSize', 14, 'FontWeight', 'bold');
% 保存图片
saveas(fig, fullfile(save_path, 'All_Coefficient_Bars.png'));
close(fig);
% 创建关联网络图
threshold = 0.05; 
[ennea_idx, mbti_idx] = find(abs(corr_matrix) > threshold);
weights = corr_matrix(sub2ind(size(corr_matrix), ennea_idx, mbti_idx));
nodes = [ennea_list(:); mbti_list(:)];
sources = ennea_idx;
targets = length(ennea_list) + mbti_idx;
G = graph(sources, targets, abs(weights), nodes);
figure('Position', [100 100 1200 800]);
h = plot(G, 'Layout', 'force',...
    'EdgeColor', [0.6 0.6 0.6],...
    'NodeColor', [repmat([1 0.5 0.5],length(ennea_list),1);...
               repmat([0.5 0.5 1],length(mbti_list),1)],...
    'MarkerSize', 4+10*normalize(G.degree,'range'),...
    'EdgeLabel', round(weights,2));
h.NodeLabel = {};
text(h.XData(length(ennea_list)+1:end),... 
     h.YData(length(ennea_list)+1:end),...  
     mbti_list,...
     'FontSize',10, 'Color','b',...
     'VerticalAlignment','top');
title(sprintf('MBTI-九型人格关联网络（|系数|>%.2f）', threshold));
saveas(gcf, fullfile(save_path, 'Association_Network.png'));
% 创建箱线图
valid_mbti = [];
[~, dominant_mbti] = max(X, [], 2); 
mbti_labels = mbti_types(dominant_mbti);
sample_threshold = 5;
for mbti = 1:length(mbti_types)
    mask = dominant_mbti == mbti;
    if sum(mask) >= sample_threshold
        valid_mbti(end+1) = mbti;
    end
end
total_mbti = length(valid_mbti);
rows = ceil(total_mbti / 3); 
fig = figure('Position', [100 100 1800, 600*rows], 'Color', 'w');
tiledlayout(rows, 3, 'TileSpacing', 'tight', 'Padding', 'compact');
label_fontsize = 8;
title_fontsize = 10;
box_linewidth = 0.8;
for plot_idx = 1:total_mbti
    mbti = valid_mbti(plot_idx);
    current_mbti = mbti_types{mbti};
    mask = dominant_mbti == mbti;
    nexttile;
    boxplot(Y(mask,:), 'Labels', ennea_types,...
        'Symbol', '+',...      % 异常值标记
        'Widths', 0.6,...      % 缩窄箱体宽度
        'Whisker', 1.5,...     % 标准IQR倍数
        'OutlierSize', 4,...   % 异常点大小
        'MedianStyle', 'line',... 
        'BoxStyle', 'outline');
    set(gca, 'FontSize', label_fontsize,...
             'XTickLabelRotation', 45,...
             'TickLength', [0.005 0.005],...
             'LineWidth', box_linewidth);
    if plot_idx <= total_mbti - 3
        set(gca, 'XTickLabel', []);
    end
    title(current_mbti, 'FontSize', title_fontsize, 'FontWeight','bold');
    ylabel('投票比例', 'FontSize', label_fontsize);
    ylim([0, max(Y(:))*1.1]);
end
if mod(total_mbti,3) ~= 0
    for k = (total_mbti+1):rows*3
        nexttile(k);
        axis off;
    end
end
sgtitle('MBTI类型对应九型人格分布', 'FontSize', 12, 'FontWeight', 'bold');
% 保存图片
saveas(fig, fullfile(save_path, 'All_MBTI_Distributions.png'));
close(fig);
% 选择前5个最具代表性的类型
sum_abs = sum(abs(corr_matrix), 1); 
[~, sorted_idx] = sort(sum_abs, 'descend');
selected_ennea = ennea_list(sorted_idx(1:5));
max_corr = max(abs(corr_matrix(sorted_idx(1:5), :)), [], 1); 
selected_mbti = mbti_list(max_corr > 0.1); 
if isempty(selected_mbti)
    error('未找到满足阈值的MBTI类型，请降低阈值');
end
X_sel = X(:, ismember(mbti_list, selected_mbti));
Y_sel = Y(:, ismember(ennea_list, selected_ennea));
data = [X_sel, Y_sel];
var_labels = [selected_mbti, selected_ennea];
n_total = length(var_labels);
fig = figure('Position', [100 100 1200 1000]);
[S, AX, BigAx, H, HAx] = plotmatrix(data);
for i = 1:n_total
    xlabel(AX(n_total, i), var_labels{i}, 'FontSize', 8, 'Rotation', 45);
end
for i = 1:n_total
    ylabel(AX(i, 1), var_labels{i}, 'FontSize', 8, 'Rotation', 0);
end
set(findobj(gcf, 'Type', 'axes'), 'FontName', 'Arial', 'Box', 'on');
colormap(jet);
% 保存图像
if ~exist(save_path, 'dir')
    mkdir(save_path);
end
saveas(fig, fullfile(save_path, 'Scatter_Matrix.png'));
close(fig);
% 合并特征并进行PCA
combined_data = [X Y];
[coeff, score] = pca(combined_data);
% 三维可视化
figure('Position', [100 100 1000 800]);
scatter3(score(:,1), score(:,2), score(:,3),...
    50, grp2idx(categorical(dominant_mbti)), 'filled');
% 添加标签
xlabel('第一主成分');
ylabel('第二主成分');
zlabel('第三主成分');
title('MBTI-九型人格特征PCA三维投影');
colorbar('Ticks',1:length(mbti_types),...
         'TickLabels',mbti_types);
grid on;
saveas(gcf, fullfile(save_path, '3D_PCA_Projection.png'));
% 输出前三主成分的累计解释方差
explained = var(score) ./ sum(var(score)) * 100;
cumsum(explained(1:3)) 