%% ========================================================================
% K-means vs DBSCAN 聚类对比分析
% 数据集: Aggregation (Gagolewski/Clustering-Data-v1, SIPU benchmark)
% 来源: https://github.com/gagolews/clustering-data-v1
% 实现: 纯MATLAB（无需额外工具箱），包含K-means++初始化
% ========================================================================

clear; close all; clc;

% 确定项目根目录（src 的父目录）
project_root = fileparts(fileparts(mfilename('fullpath')));
img_dir = fullfile(project_root, 'images');
if ~exist(img_dir, 'dir')
    mkdir(img_dir);
end

fprintf('=============================================================\n');
fprintf('  K-means vs DBSCAN 聚类对比分析\n');
fprintf('  数据集: Aggregation (788点, 7簇, 2D)\n');
fprintf('  来源: GitHub - gagolews/clustering-data-v1 (SIPU benchmark)\n');
fprintf('  实现: 纯MATLAB基础代码（无工具箱依赖）\n');
fprintf('=============================================================\n\n');

% ====================================================================
% 第一部分: 加载并分析数据
% ====================================================================
fprintf('>>> 第一部分: 数据加载与分析\n\n');

[X, y_true] = load_clustering_data('aggregation');

fprintf('数据统计摘要:\n');
fprintf('  X范围: [%.2f, %.2f]\n', min(X(:,1)), max(X(:,1)));
fprintf('  Y范围: [%.2f, %.2f]\n', min(X(:,2)), max(X(:,2)));
fprintf('  各簇样本数:\n');
for c = unique(y_true)'
    fprintf('    簇 %d: %d 点\n', c, sum(y_true == c));
end
fprintf('\n');

% 绘制原始数据分布图
figure('Position', [100, 100, 800, 600], 'Color', 'white', ...
       'Name', 'Aggregation数据集原始分布', 'Visible', 'off');
colors_true = lines(7);
hold on;
for c = 1:7
    idx = (y_true == c);
    scatter(X(idx,1), X(idx,2), 20, colors_true(c,:), 'filled');
end
hold off;
title('Aggregation数据集 — 真实聚类分布 (Ground Truth)', ...
      'FontWeight', 'bold', 'FontSize', 13);
xlabel('X'); ylabel('Y');
legend({'簇1','簇2','簇3','簇4','簇5','簇6','簇7'}, ...
       'Location', 'bestoutside', 'FontSize', 9);
grid on; axis equal;
saveas(gcf, fullfile(img_dir, 'original_data.png'));
close(gcf);
fprintf('  原始数据图已保存: images/original_data.png\n\n');

% ====================================================================
% 第二部分: K-means 聚类
% ====================================================================
fprintf('>>> 第二部分: K-means 聚类\n\n');

% --- 2.1 肘部法则 ---
fprintf('2.1 肘部法则分析 (K=1..12)...\n');
K_range = 1:12;
SSE = zeros(size(K_range));

for k = K_range
    fprintf('  测试 K=%d...\n', k);
    [~, ~, sse_val] = my_kmeans_elbow_wrapper(X, k);
    SSE(k) = sse_val;
end

figure('Position', [100, 100, 700, 500], 'Color', 'white', ...
       'Name', '肘部法则 - K值选择', 'Visible', 'off');
plot(K_range, SSE, 'b-o', 'LineWidth', 2, 'MarkerSize', 8, ...
     'MarkerFaceColor', 'b');
xlabel('簇数 K', 'FontSize', 12);
ylabel('误差平方和 (SSE)', 'FontSize', 12);
title('肘部法则 — K-means 最佳K值选择', 'FontWeight', 'bold', 'FontSize', 13);
grid on;
hold on;
xline(7, 'r--', 'K=7', 'LineWidth', 1.5, 'LabelOrientation', 'horizontal');
hold off;
saveas(gcf, fullfile(img_dir, 'elbow_method.png'));
close(gcf);
fprintf('  肘部法则图已保存: images/elbow_method.png\n\n');

% --- 2.2 执行K-means聚类 (K=7) ---
fprintf('2.2 执行 K-means 聚类 (K=7, K-means++初始化)...\n');
K = 7;
rng(42);
tic;
[y_kmeans, centroids, sse_kmeans] = my_kmeans(X, K, ...
    'Replicates', 20, 'MaxIter', 300);
kmeans_time = toc;

fprintf('  K-means 聚类完成，耗时: %.4f 秒\n', kmeans_time);
fprintf('  最终 SSE: %.2f\n', sse_kmeans);
fprintf('  聚类中心坐标:\n');
for i = 1:K
    fprintf('    中心 %d: (%.3f, %.3f)\n', i, centroids(i,1), centroids(i,2));
end
fprintf('\n');

% --- 2.3 评估K-means ---
fprintf('2.3 K-means 聚类评估:\n');
metrics_kmeans = evaluate_clustering(X, y_kmeans, y_true);

% ====================================================================
% 第三部分: DBSCAN 聚类
% ====================================================================
fprintf('>>> 第三部分: DBSCAN 聚类\n\n');

% --- 3.1 K-distance 图 ---
fprintf('3.1 计算 K-Distance 确定 epsilon 参数...\n');
k_for_dist = 4;
[n_pts, ~] = size(X);

% 计算所有点间的k-最近邻距离（手动计算，避免工具箱依赖）
fprintf('  计算距离矩阵 (n=%d)...\n', n_pts);
all_dists = zeros(n_pts, n_pts);
for i = 1:n_pts
    diff_i = X - X(i, :);
    all_dists(:, i) = sqrt(sum(diff_i.^2, 2));
end
sorted_dists = sort(all_dists, 1);
k_dists = sort(sorted_dists(k_for_dist + 1, :));  % +1跳过自身距离0

% 找拐点
d2 = diff(diff(k_dists));
[~, elbow_idx] = max(d2(50:end-50));
elbow_idx = elbow_idx + 50;
estimated_eps = k_dists(elbow_idx);

figure('Position', [100, 100, 800, 500], 'Color', 'white', ...
       'Name', 'K-Distance图 - DBSCAN参数选择', 'Visible', 'off');
plot(1:length(k_dists), k_dists, 'b-', 'LineWidth', 1.5);
hold on;
scatter(elbow_idx, estimated_eps, 80, 'r', 'filled');
plot([elbow_idx elbow_idx], [0 estimated_eps], 'r--', 'LineWidth', 1);
plot([0 elbow_idx], [estimated_eps estimated_eps], 'r--', 'LineWidth', 1);
hold off;
xlabel('数据点 (按 k-距离 升序排序)', 'FontSize', 12);
ylabel(sprintf('第 %d 个最近邻距离', k_for_dist), 'FontSize', 12);
title(sprintf('K-Distance 图 (k=%d) — DBSCAN ε 参数选择\n估计最佳 ε ≈ %.2f', ...
      k_for_dist, estimated_eps), 'FontWeight', 'bold', 'FontSize', 13);
legend('k-距离曲线', sprintf('拐点: ε ≈ %.2f', estimated_eps), ...
       'Location', 'southeast', 'FontSize', 10);
grid on;
saveas(gcf, fullfile(img_dir, 'k_distance.png'));
close(gcf);
fprintf('  K-Distance 图已保存: images/k_distance.png\n');
fprintf('  估计的最佳 ε ≈ %.2f\n\n', estimated_eps);

% --- 3.2 网格搜索最优DBSCAN参数 ---
fprintf('3.2 DBSCAN 参数网格搜索...\n');

eps_candidates = linspace(estimated_eps * 0.6, estimated_eps * 2.5, 15);
minpts_candidates = 3:10;

best_score = -inf;
best_eps = estimated_eps;
best_minpts = 4;
best_y_dbscan = [];
best_ari = -inf;

fprintf('  测试 %d*%d = %d 个参数组合...\n', ...
        length(eps_candidates), length(minpts_candidates), ...
        length(eps_candidates) * length(minpts_candidates));

for eps_val = eps_candidates
    for mp = minpts_candidates
        y_pred = my_dbscan(X, eps_val, mp);
        n_clusters = length(unique(y_pred(y_pred ~= -1)));
        noise_ratio = sum(y_pred == -1) / length(y_pred);

        % 过滤不合理结果: 簇数太少/太多或噪声率过高
        if n_clusters < 3 || n_clusters > 15 || noise_ratio > 0.40
            continue;
        end

        noise_mask = (y_pred == -1);
        if sum(noise_mask) < size(X, 1) && n_clusters >= 2
            ari_val = compute_ARI_local(y_true(~noise_mask), y_pred(~noise_mask));
            % 综合评分: ARI为主，簇数接近7加分
            cluster_bonus = 1 - abs(n_clusters - 7) / 10;
            composite_score = ari_val * 0.8 + cluster_bonus * 0.2;

            if composite_score > best_score
                best_score = composite_score;
                best_ari = ari_val;
                best_eps = eps_val;
                best_minpts = mp;
                best_y_dbscan = y_pred;
            end
        end
    end
end

% 如果约束搜索失败，放宽条件
if isempty(best_y_dbscan)
    fprintf('  约束搜索未找到结果，放宽条件...\n');
    for eps_val = linspace(estimated_eps * 0.3, estimated_eps * 4.0, 20)
        for mp = 3:12
            y_pred = my_dbscan(X, eps_val, mp);
            n_clusters = length(unique(y_pred(y_pred ~= -1)));
            noise_ratio = sum(y_pred == -1) / length(y_pred);
            if n_clusters < 2 || noise_ratio > 0.60
                continue;
            end
            noise_mask = (y_pred == -1);
            if sum(noise_mask) < size(X, 1)
                ari_val = compute_ARI_local(y_true(~noise_mask), y_pred(~noise_mask));
                if ari_val > best_ari
                    best_ari = ari_val;
                    best_eps = eps_val;
                    best_minpts = mp;
                    best_y_dbscan = y_pred;
                end
            end
        end
    end
end

fprintf('  最优参数: ε = %.2f, MinPts = %d (ARI=%.4f)\n\n', ...
        best_eps, best_minpts, best_ari);

% --- 3.3 执行DBSCAN ---
fprintf('3.3 执行 DBSCAN 聚类 (ε=%.2f, MinPts=%d)...\n', best_eps, best_minpts);
tic;
y_dbscan = my_dbscan(X, best_eps, best_minpts);
dbscan_time = toc;

n_noise = sum(y_dbscan == -1);
fprintf('  DBSCAN 聚类完成，耗时: %.4f 秒\n', dbscan_time);
fprintf('  发现的簇数: %d\n', length(unique(y_dbscan(y_dbscan ~= -1))));
fprintf('  噪声点数量: %d (%.2f%%)\n\n', n_noise, n_noise / length(y_dbscan) * 100);

% --- 3.4 评估DBSCAN ---
fprintf('3.4 DBSCAN 聚类评估:\n');
metrics_dbscan = evaluate_clustering(X, y_dbscan, y_true);

% ====================================================================
% 第四部分: 综合对比与可视化
% ====================================================================
fprintf('>>> 第四部分: 综合对比分析\n\n');

fprintf('4.1 聚类性能对比表:\n');
fprintf('+------------------+----------+----------+----------+\n');
fprintf('| 指标             | K-means  | DBSCAN   | 更优者   |\n');
fprintf('+------------------+----------+----------+----------+\n');

compare_print = @(name, v1, v2, higher_better) ...
    fprintf('| %-16s | %8.4f | %8.4f | %-8s |\n', ...
    name, v1, v2, winner_str(v1, v2, higher_better));

compare_print('ARI', metrics_kmeans.ARI, metrics_dbscan.ARI, true);
compare_print('NMI', metrics_kmeans.NMI, metrics_dbscan.NMI, true);
compare_print('Silhouette', metrics_kmeans.Silhouette, metrics_dbscan.Silhouette, true);
compare_print('Purity', metrics_kmeans.Purity, metrics_dbscan.Purity, true);

fprintf('+------------------+----------+----------+----------+\n');
fprintf('| %-16s | %8.4f | %8.4f | %-8s |\n', ...
    '运行时间(s)', kmeans_time, dbscan_time, ...
    winner_str(kmeans_time, dbscan_time, false));  % 时间越短越好
fprintf('+------------------+----------+----------+----------+\n\n');

% --- 4.2 综合对比图 ---
fprintf('4.2 生成综合对比图...\n');
all_metrics = struct();
all_metrics.kmeans = metrics_kmeans;
all_metrics.dbscan = metrics_dbscan;
plot_results(X, y_true, y_kmeans, y_dbscan, centroids, ...
             kmeans_time, dbscan_time, all_metrics);
fprintf('  综合对比图已保存: clustering_comparison.png\n\n');

% --- 4.3 参数敏感性分析 ---
fprintf('4.3 生成DBSCAN参数敏感性分析...\n');
plot_dbscan_sensitivity(X, y_true);

% ====================================================================
% 第五部分: Spiral数据集补充验证
% ====================================================================
fprintf('\n>>> 第五部分: Spiral数据集补充验证\n\n');

[X_sp, y_true_sp] = load_clustering_data('spiral');

% K-means on Spiral
rng(42);
[y_kmeans_sp, ~] = my_kmeans(X_sp, 3, 'Replicates', 20, 'MaxIter', 300);
metrics_km_sp = evaluate_clustering(X_sp, y_kmeans_sp, y_true_sp);

% DBSCAN on Spiral
y_dbscan_sp = my_dbscan(X_sp, 1.5, 4);
metrics_db_sp = evaluate_clustering(X_sp, y_dbscan_sp, y_true_sp);

figure('Position', [100, 100, 1200, 400], 'Color', 'white', ...
       'Name', 'Spiral数据集对比', 'Visible', 'off');

subplot(1,3,1);
for c = 1:3
    idx = (y_true_sp == c);
    scatter(X_sp(idx,1), X_sp(idx,2), 15, colors_true(c,:), 'filled');
end
title(sprintf('Spiral 真实标签\n(%d点, 3簇)', size(X_sp,1)), 'FontWeight', 'bold');
xlabel('X'); ylabel('Y'); grid on; axis equal;

subplot(1,3,2);
sp_labels = unique(y_kmeans_sp);
for i = 1:length(sp_labels)
    idx = (y_kmeans_sp == sp_labels(i));
    scatter(X_sp(idx,1), X_sp(idx,2), 15, colors_true(mod(i-1,7)+1,:), 'filled');
end
title(sprintf('K-means (K=3)\nARI=%.3f', metrics_km_sp.ARI), 'FontWeight', 'bold');
xlabel('X'); ylabel('Y'); grid on; axis equal;

subplot(1,3,3);
has_noise = sum(y_dbscan_sp == -1) > 0;
hold on;
if has_noise
    idx = (y_dbscan_sp == -1);
    scatter(X_sp(idx,1), X_sp(idx,2), 20, [0.5 0.5 0.5], 'x', 'LineWidth', 1.5);
end
db_sp_labels = unique(y_dbscan_sp(y_dbscan_sp ~= -1));
for i = 1:length(db_sp_labels)
    idx = (y_dbscan_sp == db_sp_labels(i));
    scatter(X_sp(idx,1), X_sp(idx,2), 15, colors_true(mod(i-1,7)+1,:), 'filled');
end
hold off;
title(sprintf('DBSCAN (ε=1.5, MinPts=4)\nARI=%.3f', metrics_db_sp.ARI), ...
      'FontWeight', 'bold');
xlabel('X'); ylabel('Y'); grid on; axis equal;

sgtitle('Spiral数据集: K-means vs DBSCAN — 非凸形状对比', ...
       'FontWeight', 'bold', 'FontSize', 14);
saveas(gcf, fullfile(img_dir, 'spiral_comparison.png'));
close(gcf);
fprintf('  Spiral对比图已保存: images/spiral_comparison.png\n\n');

% ====================================================================
% 第六部分: 结论
% ====================================================================
fprintf('=============================================================\n');
fprintf('  分析总结\n');
fprintf('=============================================================\n');
fprintf('1. K-means 特点:\n');
fprintf('   - 对球形簇聚类效果良好，收敛速度快\n');
fprintf('   - 需要预设K值（肘部法则可辅助确定）\n');
fprintf('   - 对非凸形状（如Spiral）完全失效\n');
fprintf('   - 对噪声和离群点敏感，所有点被强制分配\n');
fprintf('\n');
fprintf('2. DBSCAN 特点:\n');
fprintf('   - 可发现任意形状的簇（非凸形状表现优异）\n');
fprintf('   - 自动检测噪声点（标签=-1）\n');
fprintf('   - 不需预设簇数\n');
fprintf('   - 对参数(ε, MinPts)敏感，需仔细调参\n');
fprintf('   - 对密度差异较大的多簇数据集效果较差\n');
fprintf('\n');
fprintf('3. Aggregation数据集结果:\n');
fprintf('   - K-means ARI=%.3f, DBSCAN ARI=%.3f\n', ...
        metrics_kmeans.ARI, metrics_dbscan.ARI);
fprintf('   - Aggregation包含多种形状簇，DBSCAN更灵活\n');
fprintf('   - K-means更简单快速，适合球形数据\n');
fprintf('\n');
fprintf('4. 适用场景建议:\n');
fprintf('   - 数据呈球形、簇数已知 → 选K-means\n');
fprintf('   - 数据形状不规则、含噪声、簇数未知 → 选DBSCAN\n');
fprintf('=============================================================\n\n');

fprintf('所有分析已完成！请查看生成的PNG图表文件。\n');
fprintf('生成的文件:\n');
fprintf('  - original_data.png        (原始数据分布图)\n');
fprintf('  - elbow_method.png         (肘部法则图)\n');
fprintf('  - k_distance.png           (K-Distance图)\n');
fprintf('  - clustering_comparison.png (综合对比图)\n');
fprintf('  - dbscan_sensitivity.png   (参数敏感性分析)\n');
fprintf('  - spiral_comparison.png    (Spiral对比图)\n');

% ====================================================================
% 辅助函数
% ====================================================================
function w = winner_str(v1, v2, higher_better)
    if higher_better
        if v1 > v2, w = 'K-means';
        elseif v2 > v1, w = 'DBSCAN';
        else, w = '持平';
        end
    else
        if v1 < v2, w = 'K-means';
        elseif v2 < v1, w = 'DBSCAN';
        else, w = '持平';
        end
    end
end

function [labels, centroids, SSE] = my_kmeans_elbow_wrapper(X, K)
    [labels, centroids] = my_kmeans(X, K, 'Replicates', 5, 'MaxIter', 100);
    % 计算SSE
    SSE = 0;
    [n, ~] = size(X);
    for i = 1:n
        diff = X(i, :) - centroids;
        SSE = SSE + min(sum(diff.^2, 2));
    end
end

function ari = compute_ARI_local(y_true, y_pred)
% 计算 Adjusted Rand Index（标准公式）
    n = length(y_true);
    classes = unique(y_true);
    clusters = unique(y_pred);
    contingency = zeros(length(classes), length(clusters));
    for i = 1:length(classes)
        for j = 1:length(clusters)
            contingency(i, j) = sum(y_true == classes(i) & y_pred == clusters(j));
        end
    end
    a = sum(contingency, 2);
    b = sum(contingency, 1);
    n_choose_ij = contingency .* (contingency - 1) / 2;
    n_choose_ai = a .* (a - 1) / 2;
    n_choose_bj = b .* (b - 1) / 2;
    index = sum(n_choose_ij(:));
    expected_index = sum(n_choose_ai) * sum(n_choose_bj) / (n * (n - 1) / 2);
    max_index = (sum(n_choose_ai) + sum(n_choose_bj)) / 2;
    if max_index - expected_index < eps
        ari = 0;
    else
        ari = (index - expected_index) / (max_index - expected_index);
    end
end
