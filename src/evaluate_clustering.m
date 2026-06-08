function results = evaluate_clustering(X, y_pred, y_true)
% EVALUATE_CLUSTERING 评估聚类结果（纯MATLAB，无需工具箱）
%   results = evaluate_clustering(X, y_pred, y_true)
%   计算多个聚类评估指标
%
%   输入:
%       X      - n×d 数据矩阵
%       y_pred - n×1 聚类标签（预测）
%       y_true - n×1 真实标签
%   输出:
%       results - 结构体，包含 .ARI, .NMI, .Silhouette, .Purity, .numClusters, .noiseRatio

    results = struct();

    % 过滤噪声点（DBSCAN中标签为-1的点）
    noise_mask = (y_pred == -1);
    n_total = length(y_pred);
    n_noise = sum(noise_mask);
    n_valid = n_total - n_noise;

    results.numClusters = length(unique(y_pred(y_pred ~= -1)));
    results.noiseRatio = n_noise / n_total;

    % ---- ARI ----
    if n_noise > 0
        results.ARI = compute_ARI(y_true(~noise_mask), y_pred(~noise_mask));
    else
        results.ARI = compute_ARI(y_true, y_pred);
    end

    % ---- NMI ----
    if n_noise > 0
        results.NMI = compute_NMI(y_true(~noise_mask), y_pred(~noise_mask));
    else
        results.NMI = compute_NMI(y_true, y_pred);
    end

    % ---- Silhouette (纯MATLAB实现) ----
    if n_valid > 1 && results.numClusters > 1
        X_valid = X(~noise_mask, :);
        y_valid = y_pred(~noise_mask);
        s = my_silhouette(X_valid, y_valid);
        results.Silhouette = mean(s);
    else
        results.Silhouette = NaN;
    end

    % ---- Purity ----
    if n_noise > 0
        results.Purity = compute_purity(y_true(~noise_mask), y_pred(~noise_mask));
    else
        results.Purity = compute_purity(y_true, y_pred);
    end

    % 打印结果
    fprintf('=== 聚类评估结果 ===\n');
    fprintf('  发现的簇数: %d (不含噪声)\n', results.numClusters);
    if n_noise > 0
        fprintf('  噪声点数量: %d (%.2f%%)\n', n_noise, results.noiseRatio * 100);
    end
    fprintf('  ARI (调整兰德指数): %.4f\n', results.ARI);
    fprintf('  NMI (归一化互信息): %.4f\n', results.NMI);
    fprintf('  Silhouette (轮廓系数): %.4f\n', results.Silhouette);
    fprintf('  Purity (纯度): %.4f\n', results.Purity);
    fprintf('\n');
end

% ========== 轮廓系数 (纯MATLAB实现) ==========
function s = my_silhouette(X, labels)
% 计算轮廓系数（无需Statistics Toolbox）
    n = size(X, 1);
    s = zeros(n, 1);
    clusters = unique(labels);
    n_clusters = length(clusters);

    if n_clusters < 2
        s(:) = 0;
        return;
    end

    for i = 1:n
        % a(i): 点i到同簇其他点的平均距离
        same_cluster = find(labels == labels(i) & (1:n)' ~= i);
        if ~isempty(same_cluster)
            diff_same = X(same_cluster, :) - X(i, :);
            a_i = mean(sqrt(sum(diff_same.^2, 2)));
        else
            a_i = 0;
        end

        % b(i): 点i到最近的其他簇的平均距离
        b_i = inf;
        for c = 1:n_clusters
            if clusters(c) == labels(i)
                continue;
            end
            other_cluster = find(labels == clusters(c));
            if ~isempty(other_cluster)
                diff_other = X(other_cluster, :) - X(i, :);
                mean_dist = mean(sqrt(sum(diff_other.^2, 2)));
                b_i = min(b_i, mean_dist);
            end
        end

        if max(a_i, b_i) == 0
            s(i) = 0;
        else
            s(i) = (b_i - a_i) / max(a_i, b_i);
        end
    end
end

% ========== ARI ==========
function ari = compute_ARI(y_true, y_pred)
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

    % 使用组合数 C(x,2) = x*(x-1)/2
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

% ========== NMI ==========
function nmi = compute_NMI(y_true, y_pred)
    n = length(y_true);
    classes = unique(y_true);
    clusters = unique(y_pred);

    contingency = zeros(length(classes), length(clusters));
    for i = 1:length(classes)
        for j = 1:length(clusters)
            contingency(i, j) = sum(y_true == classes(i) & y_pred == clusters(j));
        end
    end

    p_class = sum(contingency, 2) / n;
    p_clust = sum(contingency, 1) / n;
    p_joint = contingency / n;

    MI = 0;
    for i = 1:length(classes)
        for j = 1:length(clusters)
            if p_joint(i, j) > 0
                MI = MI + p_joint(i, j) * log(p_joint(i, j) / (p_class(i) * p_clust(j)));
            end
        end
    end

    H_class = -sum(p_class(p_class > 0) .* log(p_class(p_class > 0)));
    H_clust = -sum(p_clust(p_clust > 0) .* log(p_clust(p_clust > 0)));

    if H_class + H_clust == 0
        nmi = 0;
    else
        nmi = 2 * MI / (H_class + H_clust);
    end
end

% ========== Purity ==========
function purity = compute_purity(y_true, y_pred)
    n = length(y_true);
    classes = unique(y_true);
    clusters = unique(y_pred);

    contingency = zeros(length(classes), length(clusters));
    for i = 1:length(classes)
        for j = 1:length(clusters)
            contingency(i, j) = sum(y_true == classes(i) & y_pred == clusters(j));
        end
    end

    purity = sum(max(contingency, [], 1)) / n;
end
