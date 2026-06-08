function plot_results(X, y_true, y_kmeans, y_dbscan, centroids, kmeans_time, dbscan_time, metrics)
% PLOT_RESULTS 绘制全部聚类结果对比图（纯MATLAB，无需工具箱）

    % 确定项目根目录，保存到 images/
    project_root = fileparts(fileparts(mfilename('fullpath')));
    img_dir = fullfile(project_root, 'images');
    if ~exist(img_dir, 'dir')
        mkdir(img_dir);
    end

    set(groot, 'DefaultAxesFontSize', 9);
    set(groot, 'DefaultTextFontSize', 9);

    figure('Position', [50, 50, 1600, 900], 'Name', 'K-means vs DBSCAN 聚类对比分析', ...
           'Color', 'white', 'NumberTitle', 'off');

    colors_kmeans = lines(7);
    colors_dbscan = lines(10);
    colors_true = lines(7);

    % ============ 图1: 原始数据（真实标签） ============
    subplot(2, 3, 1);
    labels_unique = unique(y_true);
    hold on;
    for i = 1:length(labels_unique)
        idx = (y_true == labels_unique(i));
        scatter(X(idx, 1), X(idx, 2), 15, colors_true(i, :), 'filled', ...
                'DisplayName', ['簇 ' num2str(labels_unique(i))]);
    end
    hold off;
    title(sprintf('原始数据 (真实标签)\n%d个点, %d个簇', size(X,1), length(labels_unique)), ...
          'FontWeight', 'bold', 'FontSize', 11);
    xlabel('X'); ylabel('Y');
    legend('Location', 'bestoutside', 'FontSize', 7);
    grid on; axis equal;

    % ============ 图2: K-means聚类结果 ============
    subplot(2, 3, 2);
    k_labels = unique(y_kmeans);
    n_k = length(k_labels);
    hold on;
    for i = 1:n_k
        idx = (y_kmeans == k_labels(i));
        scatter(X(idx, 1), X(idx, 2), 15, colors_kmeans(mod(i-1, 7)+1, :), 'filled');
    end
    scatter(centroids(:,1), centroids(:,2), 120, 'r', 'p', 'filled', ...
            'MarkerEdgeColor', 'k', 'LineWidth', 1.5, 'DisplayName', '聚类中心');
    hold off;
    title(sprintf('K-means 聚类结果 (K=%d)\nARI=%.3f, Silhouette=%.3f, 耗时%.3fs', ...
          n_k, metrics.kmeans.ARI, metrics.kmeans.Silhouette, kmeans_time), ...
          'FontWeight', 'bold', 'FontSize', 11);
    xlabel('X'); ylabel('Y');
    legend('Location', 'bestoutside', 'FontSize', 7);
    grid on; axis equal;

    % ============ 图3: DBSCAN聚类结果 ============
    subplot(2, 3, 3);
    n_clusters_db = metrics.dbscan.numClusters;
    has_noise = metrics.dbscan.noiseRatio > 0;

    hold on;
    if has_noise
        noise_idx = (y_dbscan == -1);
        scatter(X(noise_idx, 1), X(noise_idx, 2), 20, [0.5 0.5 0.5], 'x', ...
                'LineWidth', 1.5, 'DisplayName', sprintf('噪声 (%d点)', sum(noise_idx)));
    end

    db_labels = unique(y_dbscan(y_dbscan ~= -1));
    for i = 1:length(db_labels)
        idx = (y_dbscan == db_labels(i));
        scatter(X(idx, 1), X(idx, 2), 15, colors_dbscan(mod(i-1, 10)+1, :), 'filled', ...
                'DisplayName', ['簇 ' num2str(db_labels(i))]);
    end
    hold off;

    title_str = sprintf('DBSCAN 聚类结果\n簇数=%d, ARI=%.3f, Silhouette=%.3f, 耗时%.3fs', ...
          n_clusters_db, metrics.dbscan.ARI, metrics.dbscan.Silhouette, dbscan_time);
    if has_noise
        title_str = [title_str sprintf('\n噪声率=%.1f%%', metrics.dbscan.noiseRatio * 100)];
    end
    title(title_str, 'FontWeight', 'bold', 'FontSize', 11);
    xlabel('X'); ylabel('Y');
    legend('Location', 'bestoutside', 'FontSize', 7);
    grid on; axis equal;

    % ============ 图4: 评估指标对比柱状图 ============
    subplot(2, 3, 4);
    metric_names = {'ARI', 'NMI', 'Purity', 'Silhouette'};
    metric_vals_kmeans = [metrics.kmeans.ARI, metrics.kmeans.NMI, ...
                          metrics.kmeans.Purity, metrics.kmeans.Silhouette];
    metric_vals_dbscan = [metrics.dbscan.ARI, metrics.dbscan.NMI, ...
                          metrics.dbscan.Purity, metrics.dbscan.Silhouette];

    b = bar([metric_vals_kmeans; metric_vals_dbscan]', 'grouped');
    b(1).FaceColor = [0.2 0.6 0.8];
    b(2).FaceColor = [0.9 0.4 0.1];
    set(gca, 'XTickLabel', metric_names);
    ylabel('得分'); ylim([0 1.05]);
    title('聚类性能指标对比', 'FontWeight', 'bold', 'FontSize', 11);
    legend('K-means', 'DBSCAN', 'Location', 'northwest', 'FontSize', 8);
    grid on;

    for i = 1:4
        text(i - 0.15, metric_vals_kmeans(i) + 0.03, sprintf('%.3f', metric_vals_kmeans(i)), ...
             'FontSize', 7, 'Color', [0.2 0.6 0.8], 'FontWeight', 'bold');
        text(i + 0.15, metric_vals_dbscan(i) + 0.03, sprintf('%.3f', metric_vals_dbscan(i)), ...
             'FontSize', 7, 'Color', [0.9 0.4 0.1], 'FontWeight', 'bold');
    end

    % ============ 图5: 肘部法则 ============
    subplot(2, 3, 5);
    K_range = 1:12;
    SSE = zeros(size(K_range));

    for k = K_range
        [dummy1, dummy2, sumd] = my_kmeans_elbow(X, k);
        SSE(k) = sumd;
    end

    plot(K_range, SSE, 'b-o', 'LineWidth', 1.5, 'MarkerSize', 6, ...
         'MarkerFaceColor', 'b');
    hold on;
    plot([7 7], [0 max(SSE)], 'r--', 'LineWidth', 1);
    hold off;
    xlabel('簇数 K');
    ylabel('SSE (误差平方和)');
    title('肘部法则 — K-means最佳K值选择', 'FontWeight', 'bold', 'FontSize', 11);
    legend('SSE曲线', 'K=7 (真实簇数)', 'Location', 'northeast', 'FontSize', 8);
    grid on;

    % ============ 图6: K-distance 图 (纯MATLAB) ============
    subplot(2, 3, 6);
    k_for_dist = 4;

    % 计算k-距离（手动实现knnsearch）
    n = size(X, 1);
    all_dists = zeros(n, n);
    for i = 1:n
        dx = X - X(i, :);
        all_dists(:, i) = sqrt(sum(dx.^2, 2));
    end

    % 排序并取第k个最近邻（跳过自身，即第1列）
    sorted_dists = sort(all_dists, 1);
    k_dist = sort(sorted_dists(k_for_dist + 1, :));  % +1跳过自己

    d2 = diff(diff(k_dist));
    [dummy_max, elbow_idx] = max(d2(50:end-50));
    elbow_idx = elbow_idx + 50;
    estimated_eps = k_dist(elbow_idx);

    plot(1:length(k_dist), k_dist, 'b-', 'LineWidth', 1.5);
    hold on;
    scatter(elbow_idx, estimated_eps, 50, 'r', 'filled');
    plot([elbow_idx elbow_idx], [0 estimated_eps], 'r--', 'LineWidth', 1);
    plot([0 elbow_idx], [estimated_eps estimated_eps], 'r--', 'LineWidth', 1);
    hold off;
    xlabel('数据点 (按k-距离升序排序)');
    ylabel(sprintf('第%d个最近邻距离', k_for_dist));
    title(sprintf('K-Distance 图 (k=%d) — DBSCAN ε 参数选择', k_for_dist), ...
          'FontWeight', 'bold', 'FontSize', 11);
    legend('k-距离曲线', sprintf('拐点 ε≈%.2f', estimated_eps), ...
           'Location', 'southeast', 'FontSize', 8);
    grid on;

    saveas(gcf, fullfile(img_dir, 'clustering_comparison.png'));
    fprintf('图表已保存为: images/clustering_comparison.png\n');
end

function [dummy1, dummy2, SSE] = my_kmeans_elbow(X, K)
% 简化的K-means（仅返回SSE，用于肘部法则）
    [dummy1, centroids] = my_kmeans(X, K, 'Replicates', 5, 'MaxIter', 100);
    dummy2 = centroids;  % 占位，保持输出参数完整
    n = size(X, 1);
    SSE = 0;
    for i = 1:n
        diff = X(i, :) - centroids;
        SSE = SSE + min(sum(diff.^2, 2));
    end
end
