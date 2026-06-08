function plot_dbscan_sensitivity(X, y_true)
% PLOT_DBSCAN_SENSITIVITY 绘制DBSCAN参数敏感性分析热力图（纯MATLAB）

    % 确定项目根目录，保存到 images/
    project_root = fileparts(fileparts(mfilename('fullpath')));
    img_dir = fullfile(project_root, 'images');
    if ~exist(img_dir, 'dir')
        mkdir(img_dir);
    end

    figure('Position', [100, 100, 1400, 500], 'Name', 'DBSCAN参数敏感性分析', ...
           'Color', 'white', 'NumberTitle', 'off');

    eps_range = 0.5:0.25:3.5;
    minpts_range = 3:2:11;

    n_eps = length(eps_range);
    n_mp = length(minpts_range);

    ARI_grid = zeros(n_eps, n_mp);
    NMI_grid = zeros(n_eps, n_mp);
    nClust_grid = zeros(n_eps, n_mp);
    noise_grid = zeros(n_eps, n_mp);

    for i = 1:n_eps
        for j = 1:n_mp
            y_pred = my_dbscan(X, eps_range(i), minpts_range(j));

            if length(unique(y_pred)) == 1 && y_pred(1) == -1
                ARI_grid(i, j) = 0;
                NMI_grid(i, j) = 0;
                nClust_grid(i, j) = 0;
                noise_grid(i, j) = 1;
                continue;
            end

            noise_mask = (y_pred == -1);
            if sum(noise_mask) < length(y_pred)
                y_valid = y_pred(~noise_mask);
                yt_valid = y_true(~noise_mask);
                ARI_grid(i, j) = compute_ARI_sens(yt_valid, y_valid);
                NMI_grid(i, j) = compute_NMI_sens(yt_valid, y_valid);
            end
            nClust_grid(i, j) = length(unique(y_pred(y_pred ~= -1)));
            noise_grid(i, j) = sum(noise_mask) / length(y_pred);
        end
    end

    subplot(1, 4, 1);
    imagesc(minpts_range, eps_range, ARI_grid);
    colorbar; colormap(jet);
    xlabel('MinPts'); ylabel('\epsilon');
    title('ARI (调整兰德指数)', 'FontWeight', 'bold');
    set(gca, 'YDir', 'normal');

    subplot(1, 4, 2);
    imagesc(minpts_range, eps_range, NMI_grid);
    colorbar; colormap(jet);
    xlabel('MinPts'); ylabel('\epsilon');
    title('NMI (归一化互信息)', 'FontWeight', 'bold');
    set(gca, 'YDir', 'normal');

    subplot(1, 4, 3);
    imagesc(minpts_range, eps_range, nClust_grid);
    colorbar; colormap(jet);
    xlabel('MinPts'); ylabel('\epsilon');
    title('发现的簇数', 'FontWeight', 'bold');
    set(gca, 'YDir', 'normal');

    subplot(1, 4, 4);
    imagesc(minpts_range, eps_range, noise_grid * 100);
    colorbar; colormap(jet);
    xlabel('MinPts'); ylabel('\epsilon');
    title('噪声点比例 (%)', 'FontWeight', 'bold');
    set(gca, 'YDir', 'normal');

    sgtitle('DBSCAN 参数 (\epsilon, MinPts) 敏感性分析', 'FontWeight', 'bold', 'FontSize', 13);
    saveas(gcf, fullfile(img_dir, 'dbscan_sensitivity.png'));
    fprintf('敏感性分析图已保存为: images/dbscan_sensitivity.png\n');
end

function ari = compute_ARI_sens(y_true, y_pred)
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

function nmi = compute_NMI_sens(y_true, y_pred)
% 计算 Normalized Mutual Information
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
