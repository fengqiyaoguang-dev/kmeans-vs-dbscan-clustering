function labels = my_dbscan(X, epsilon, minpts)
% MY_DBSCAN 纯MATLAB实现的DBSCAN聚类算法（无需工具箱）
%   labels = my_dbscan(X, epsilon, minpts)
%
%   输入:
%       X       - n×d 数据矩阵
%       epsilon - 邻域半径
%       minpts  - 核心点最小邻居数
%   输出:
%       labels  - n×1 聚类标签（-1表示噪声点, ≥1表示簇编号）

    [n, d] = size(X);
    labels = zeros(n, 1);  % 0 = 未访问
    cluster_id = 0;

    % 预计算距离矩阵（对于大数据集可改用KD树等加速）
    % 这里使用逐点计算以保持纯MATLAB兼容性

    for i = 1:n
        if labels(i) ~= 0
            continue;  % 已访问
        end

        % 找到epsilon邻域内的所有点
        neighbors = region_query(X, i, epsilon);

        if length(neighbors) < minpts
            % 不是核心点，标记为噪声（后续可能被归入某个簇）
            labels(i) = -1;
        else
            % 是核心点，扩展新簇
            cluster_id = cluster_id + 1;
            labels = expand_cluster(X, labels, i, neighbors, cluster_id, epsilon, minpts);
        end
    end
end

function neighbors = region_query(X, idx, epsilon)
% 查找点idx的epsilon邻域内的所有点
    [n, ~] = size(X);
    point = X(idx, :);
    % 计算到所有点的欧氏距离
    diff = X - point;
    dists = sqrt(sum(diff.^2, 2));
    neighbors = find(dists <= epsilon);
end

function labels = expand_cluster(X, labels, point_idx, neighbors, cluster_id, epsilon, minpts)
% 从核心点扩展簇
    labels(point_idx) = cluster_id;

    i = 1;
    while i <= length(neighbors)
        neighbor_idx = neighbors(i);

        if labels(neighbor_idx) == -1
            % 之前标记的噪声点，现在是边界点
            labels(neighbor_idx) = cluster_id;
        elseif labels(neighbor_idx) == 0
            % 未访问的点
            labels(neighbor_idx) = cluster_id;

            % 查找该点的邻居
            new_neighbors = region_query(X, neighbor_idx, epsilon);

            if length(new_neighbors) >= minpts
                % 是核心点，将其邻居加入队列
                for j = 1:length(new_neighbors)
                    if ~ismember(new_neighbors(j), neighbors)
                        neighbors(end + 1) = new_neighbors(j); %#ok<AGROW>
                    end
                end
            end
        end
        % else: 该点已有标签（属于其他簇），保持不变

        i = i + 1;
    end
end
