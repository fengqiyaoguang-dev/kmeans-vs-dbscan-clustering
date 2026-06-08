function [X, y_true] = load_clustering_data(dataset_name)
% LOAD_CLUSTERING_DATA 加载聚类benchmark数据集
%   [X, y_true] = load_clustering_data(dataset_name)
%   从本地.gz文件加载数据，返回数据矩阵X和真实标签y_true
%
%   输入:
%       dataset_name - 数据集名称，可选: 'aggregation', 'spiral'
%   输出:
%       X      - n×2 数据矩阵 (x, y坐标)
%       y_true - n×1 真实标签向量 (1-based整数)

    fprintf('=== 加载数据集: %s ===\n', dataset_name);

    % 构建文件路径（从项目根目录下的 data/ 子目录查找）
    project_root = fileparts(fileparts(mfilename('fullpath')));
    data_dir = fullfile(project_root, 'data');
    data_file = fullfile(data_dir, [dataset_name, '.data.gz']);
    label_file = fullfile(data_dir, [dataset_name, '.labels0.gz']);

    % 检查文件是否存在（同时兼容扁平目录结构，便于直接运行）
    if ~isfile(data_file) || ~isfile(label_file)
        data_file = [dataset_name, '.data.gz'];
        label_file = [dataset_name, '.labels0.gz'];
    end
    if ~isfile(data_file) || ~isfile(label_file)
        error('数据文件不存在: %s 或 %s', data_file, label_file);
    end

    % 解压并读取数据
    % gunzip 解压到临时文件
    data_tmp = gunzip(data_file, tempdir);
    label_tmp = gunzip(label_file, tempdir);

    % 读取数据矩阵 (空格分隔的数值)
    X = readmatrix(data_tmp{1}, 'FileType', 'text');

    % 读取标签 (每行一个整数)
    y_true = readmatrix(label_tmp{1}, 'FileType', 'text');

    % 清理临时文件
    delete(data_tmp{1});
    delete(label_tmp{1});

    % 检查标签是否从0开始（0-based转1-based）
    if min(y_true) == 0
        y_true = y_true + 1;
    end

    fprintf('  数据点数: %d\n', size(X, 1));
    fprintf('  数据维度: %d\n', size(X, 2));
    fprintf('  真实簇数: %d\n', length(unique(y_true)));
    fprintf('  各簇样本数:\n');
    labels_unique = unique(y_true);
    for i = 1:length(labels_unique)
        fprintf('    簇 %d: %d 个点\n', labels_unique(i), sum(y_true == labels_unique(i)));
    end
    fprintf('\n');
end
