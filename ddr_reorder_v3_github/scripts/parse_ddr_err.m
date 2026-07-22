% parse_ddr_err.m — 解析 DDR Reorder 错误寄存器数据
% 支持两种模式:
%   1. SSH远程读取:    parse_ddr_err('ssh', 'board_ip')
%   2. 本地CSV导入:    parse_ddr_err('file', 'data.csv')

function data = parse_ddr_err(mode, arg)
    if nargin < 1, mode = 'file'; end

    switch mode
        case 'ssh'
            % SSH 到板子, 实时读取寄存器并返回
            board_ip = arg;
            data = read_via_ssh(board_ip);
        case 'file'
            % 导入本地 CSV 文件 (板端 read_regs.sh 输出)
            csv_file = arg;
            data = import_csv(csv_file);
        otherwise
            error('Mode: ''ssh'' or ''file''');
    end

    % 打印摘要
    fprintf('\n===== DDR Reorder Error Summary =====\n');
    fprintf('Records:  %d\n', height(data));
    fprintf('Phase:    %s\n', mat2str(unique(data.phase)));
    fprintf('Err Cnt:  %s\n', mat2str(unique(data.err_cnt)));

    if any(data.first_valid)
        fprintf('First Error:\n');
        fprintf('  Burst:   %d\n', data.first_burst(find(data.first_valid,1)));
        fprintf('  Beat:    %d\n', data.first_beat(find(data.first_valid,1)));
        fprintf('  Lane:    %d\n', data.first_lane(find(data.first_valid,1)));
        fprintf('  Expected: 0x%08X\n', data.expected(find(data.first_valid,1)));
        fprintf('  Actual:   0x%08X\n', data.actual(find(data.first_valid,1)));

        % 错误位分析
        xor_val = bitxor(data.expected(1), data.actual(1));
        bad_bits = find(bitget(xor_val, 1:32));
        fprintf('  Bad bits: [%s]\n', strjoin(string(bad_bits), ', '));
    end
    fprintf('=======================================\n');
end

function data = read_via_ssh(board_ip)
    % SSH 读取单次
    cmd = sprintf('ssh root@%s "dd if=/dev/xdma0_user bs=4 count=8 2>/dev/null | hexdump -v -e ''8/4 \\"%%%%08x \\"''"', board_ip);
    [status, output] = system(cmd);

    if status ~= 0
        error('SSH failed: %s', output);
    end

    data = parse_hex_str(output);
end

function data = parse_hex_str(hex_str)
    % 解析 hexdump 输出为 MATLAB table
    % hex_str: "dca00004 00000020 00800000 00000000 00000000 deadbeef ..."
    vals = sscanf(hex_str, '%x');
    if length(vals) < 6
        error('Expected 6+ register values, got %d', length(vals));
    end

    R0 = vals(1);  % {err_cnt[15:0], 12'd0, phase[3:0]}
    R1 = vals(2);  % {5'd0, burst[15:0], beat[5:0], lane[3:0], valid}
    R2 = vals(3);  % expected
    R3 = vals(4);  % actual
    R4 = vals(5);  % valid_alt

    phase       = bitand(R0, 0xF);
    err_cnt     = bitshift(R0, -16);
    first_valid = bitand(R1, 1);
    first_beat  = bitand(bitshift(R1, -5), 0x3F);
    first_lane  = bitand(bitshift(R1, -1), 0xF);
    first_burst = bitand(bitshift(R1, -11), 0xFFFF);
    expected    = R2;
    actual      = R3;
    valid_alt   = bitand(R4, 1);
    deadbeef    = vals(6);  % 连通性验证

    if deadbeef ~= hex2dec('DEADBEEF')
        warning('DEADBEEF check failed (0x%08X) — AXI4-Lite may not be connected', deadbeef);
    end

    data = table(phase, err_cnt, first_valid, first_burst, first_beat, first_lane, ...
                 expected, actual, valid_alt, deadbeef);
end

function data = import_csv(csv_file)
    % 导入 read_regs.sh 生成的 CSV
    opts = detectImportOptions(csv_file, 'FileType', 'text', 'CommentStyle', '#');
    opts.VariableNames = {'timestamp', 'phase', 'err_cnt', 'first_valid', ...
                          'first_burst', 'first_beat', 'first_lane', 'expected', 'actual'};
    data = readtable(csv_file, opts);

    if isempty(data)
        warning('CSV file empty or not found: %s', csv_file);
    end
end
