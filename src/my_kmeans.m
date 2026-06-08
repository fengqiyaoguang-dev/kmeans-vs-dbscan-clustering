function [labels, centroids, SSE] = my_kmeans(X, K, varargin)
% MY_KMEANS 纯MATLAB实现的K-means聚类（无需工具箱）
%   [labels, centroids, SSE] = my_kmeans(X, K)
%   [labels, centroids, SSE] = my_kmeans(X, K, 'Replicates', 10, 'MaxIter', 300)
%
%   输入:
%       X      - n×d 数据矩阵
%       K      - 簇数
%   可选参数:
%       'Replicates' - 重复运行次数（取SSE最小的那次）, 默认10
%       'MaxIter'    - 每次运行的最大迭代次数, 默认300
%   输出:
%       labels    - n×1 簇标签
%       centroids - K×d 簇中心坐标
%       SSE       - 误差平方和

    % 解析参数
    p = inputParser;
    addRequired(p, 'X', @isnumeric);
    addRequired(p, 'K', @(x) isnumeric(x) && x > 0);
    addParameter(p, 'Replicates', 10, @isnumeric);
    addParameter(p, 'MaxIter', 300, @isnumeric);
    parse(p, X, K, varargin{:});

    n_replicates = p.Results.Replicates;
    max_iter = p.Results.MaxIter;
    [n, d] = size(X);

    best_SSE = inf;
    best_labels = [];
    best_centroids = [];

    for rep = 1:n_replicates
        % K-means++ 初始化
        centroids = kmeanspp_init(X, K);

        for iter = 1:max_iter
            % E步: 分配点到最近中心
            distances = pdist2_manual(X, centroids);
            [~, labels] = min(distances, [], 2);

            % M步: 更新中心
            new_centroids = zeros(K, d);
            for k = 1:K
                cluster_points = X(labels == k, :);
                if isempty(cluster_points)
                    % 空簇: 重新初始化为距离最远点
                    all_dists = sum(distances, 2);
                    [~, farthest] = max(all_dists);
                    new_centroids(k, :) = X(farthest, :);
                else
                    new_centroids(k, :) = mean(cluster_points, 1);
                end
            end

            % 检查收敛
            if max(max(abs(new_centroids - centroids))) < 1e-6
                centroids = new_centroids;
                break;
            end
            centroids = new_centroids;
        end

        % 计算SSE
        distances = pdist2_manual(X, centroids);
        [min_dists, labels] = min(distances, [], 2);
        SSE = sum(min_dists);

        if SSE < best_SSE
            best_SSE = SSE;
            best_labels = labels;
            best_centroids = centroids;
        end
    end

    labels = best_labels;
    centroids = best_centroids;
    SSE = best_SSE;
end

function centroids = kmeanspp_init(X, K)
% K-means++ 初始化
    [n, d] = size(X);
    centroids = zeros(K, d);

    % 随机选择第一个中心
    centroids(1, :) = X(randi(n), :);

    for k = 2:K
        % 计算每个点到最近中心的距离
        dists = pdist2_manual(X, centroids(1:k-1, :));
        min_dists = min(dists, [], 2);

        % 按距离平方加权随机选择下一个中心
        probs = min_dists / sum(min_dists);
        cumprobs = cumsum(probs);
        r = rand();
        centroids(k, :) = X(find(cumprobs >= r, 1, 'first'), :);
    end
end

function D = pdist2_manual(X, C)
% 计算欧氏距离矩阵（无需Statistics Toolbox）
% X: n×d, C: m×d  →  D: n×m
    n = size(X, 1);
    m = size(C, 1);
    D = zeros(n, m);
    for j = 1:m
        diff = X - C(j, :);
        D(:, j) = sqrt(sum(diff.^2, 2));
    end
end
