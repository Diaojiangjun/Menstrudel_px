import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../services/cycle_service.dart';
import '../services/export_service.dart';
import '../services/storage_service.dart';
import '../services/webdav_credential_store.dart';
import '../services/webdav_service.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';
import '../widgets/content_frame.dart';
import '../widgets/settings_card.dart';

/// WebDAV 云同步配置页。
///
/// **只在用户主动点击时联网**：不做后台自动同步。
/// 云端文件始终是「同步密码」加密的 `.zhixu` 密文；
/// WebDAV 密码与同步密码只存系统安全存储，不写入设置 / 备份。
class WebDavScreen extends StatefulWidget {
  const WebDavScreen({super.key});

  @override
  State<WebDavScreen> createState() => _WebDavScreenState();
}

class _WebDavScreenState extends State<WebDavScreen> {
  final _urlController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _syncPasswordController = TextEditingController();

  final WebDavCredentialStore _credentials = SecureWebDavCredentialStore();

  bool _passwordObscured = true;
  bool _syncPasswordObscured = true;

  /// 安全存储中是否已有凭据（只读布尔，不暴露明文）。
  bool _hasPassword = false;
  bool _hasSyncPassword = false;

  /// 同步 / 连接测试进行中，按钮统一禁用，避免重复请求。
  bool _busy = false;

  /// 上次成功同步时间文案；null 表示从未同步。
  String? _lastSyncText;

  @override
  void initState() {
    super.initState();
    final settings = StorageService().getSettings();
    _urlController.text = settings.webdavUrl;
    _usernameController.text = settings.webdavUsername;
    _lastSyncText = _formatSyncTime(settings.webdavLastSyncEpochMs);
    _loadCredentialState();
  }

  @override
  void dispose() {
    _urlController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _syncPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadCredentialState() async {
    final password = await _credentials.readPassword();
    final syncPassword = await _credentials.readSyncPassword();
    if (!mounted) return;
    setState(() {
      _hasPassword = password != null;
      _hasSyncPassword = syncPassword != null;
    });
  }

  String? _formatSyncTime(int? epochMs) {
    if (epochMs == null) return null;
    final d = DateTime.fromMillisecondsSinceEpoch(epochMs);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} '
        '${two(d.hour)}:${two(d.minute)}';
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(text), persist: false));
  }

  /// 校验并保存配置：地址 / 用户名 → 设置；密码 → 系统安全存储。
  ///
  /// [silent] 为 true 时不弹「已保存」提示（供上传 / 恢复前自动落盘）。
  Future<bool> _saveConfig({bool silent = false}) async {
    final url = _urlController.text.trim();
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();
    final syncPassword = _syncPasswordController.text.trim();

    if (url.isEmpty ||
        !(url.startsWith('http://') || url.startsWith('https://'))) {
      _showMessage(tr('WebDAV 地址需以 http:// 或 https:// 开头'));
      return false;
    }
    if (username.isEmpty) {
      _showMessage(tr('请填写 WebDAV 用户名'));
      return false;
    }
    if (password.isEmpty && !_hasPassword) {
      _showMessage(tr('请填写 WebDAV 密码'));
      return false;
    }
    if (syncPassword.isEmpty && !_hasSyncPassword) {
      _showMessage(tr('请设置同步密码（至少 6 位）'));
      return false;
    }
    if (syncPassword.isNotEmpty && syncPassword.length < 6) {
      _showMessage(tr('同步密码至少 6 位'));
      return false;
    }

    await CycleService.instance.patchSettings((settings) {
      settings.webdavUrl = url;
      settings.webdavUsername = username;
    });
    if (password.isNotEmpty) {
      await _credentials.writePassword(password);
    }
    if (syncPassword.isNotEmpty) {
      await _credentials.writeSyncPassword(syncPassword);
    }
    _passwordController.clear();
    _syncPasswordController.clear();
    if (!mounted) return true;
    setState(() {
      _hasPassword = true;
      _hasSyncPassword = true;
    });
    if (!silent) {
      _showMessage(tr('已保存配置（密码仅存系统安全存储）'));
    }
    return true;
  }

  /// 当前生效的 WebDAV 密码：优先取输入框，其次安全存储。
  Future<String?> _effectivePassword() async {
    final input = _passwordController.text.trim();
    if (input.isNotEmpty) return input;
    return _credentials.readPassword();
  }

  Future<void> _testConnection() async {
    if (_busy) return;
    final url = _urlController.text.trim();
    final username = _usernameController.text.trim();
    if (url.isEmpty) {
      _showMessage(tr('请先填写 WebDAV 地址'));
      return;
    }
    if (username.isEmpty) {
      _showMessage(tr('请先填写 WebDAV 用户名'));
      return;
    }
    final password = await _effectivePassword();
    if (password == null) {
      _showMessage(tr('请先填写或保存 WebDAV 密码'));
      return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      await WebDavService.instance.testConnection(
        url: url,
        username: username,
        password: password,
      );
      _showMessage(tr('连接成功，可以上传或恢复备份'));
    } on WebDavException catch (e) {
      _showMessage(e.message);
    } catch (e) {
      _showMessage(tr('连接失败：{error}', {'error': e}));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _upload() async {
    if (_busy) return;
    if (!await _saveConfig(silent: true)) return;
    if (!mounted) return;
    final settings = StorageService().getSettings();
    setState(() => _busy = true);
    try {
      final logs = CycleService.instance.logs;
      await WebDavService.instance.upload(logs: logs, settings: settings);
      final now = DateTime.now();
      await CycleService.instance.patchSettings(
        (s) => s.webdavLastSyncEpochMs = now.millisecondsSinceEpoch,
      );
      if (mounted) {
        setState(() {
          _lastSyncText = _formatSyncTime(now.millisecondsSinceEpoch);
        });
      }
      _showMessage(
        tr('已上传 {n} 条记录（同步密码加密）', {'n': logs.length}),
      );
    } on WebDavException catch (e) {
      _showMessage(e.message);
    } catch (e) {
      _showMessage(tr('上传失败：{error}', {'error': e}));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    if (_busy) return;
    if (!await _saveConfig(silent: true)) return;
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('从云端恢复')),
        content: Text(
          tr('将用云端备份覆盖本机记录与设置。\n恢复前会自动做一次本地备份。'),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('取消')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('确认恢复')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final settings = StorageService().getSettings();
    setState(() => _busy = true);
    try {
      // 恢复前先落一份本地明文备份，避免误操作丢失本机数据。
      await ExportService.exportBackup(
        CycleService.instance.logs,
        settings,
        prefix: 'pre_restore',
      );
      final (restoredSettings, logs) = await WebDavService.instance.download(
        settings: settings,
      );
      await CycleService.instance.restoreBackup(restoredSettings, logs);
      final now = DateTime.now();
      await CycleService.instance.patchSettings(
        (s) => s.webdavLastSyncEpochMs = now.millisecondsSinceEpoch,
      );
      if (mounted) {
        setState(() {
          _urlController.text = StorageService().getSettings().webdavUrl;
          _usernameController.text = StorageService()
              .getSettings()
              .webdavUsername;
          _lastSyncText = _formatSyncTime(now.millisecondsSinceEpoch);
        });
      }
      _showMessage(
        tr('已恢复 {n} 条记录（恢复前已自动本地备份）', {'n': logs.length}),
      );
    } on WebDavException catch (e) {
      _showMessage(e.message);
    } on FormatException catch (e) {
      _showMessage(e.message);
    } catch (e) {
      _showMessage(tr('恢复失败：{error}', {'error': e}));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);

    return Scaffold(
      backgroundColor: palette.bgPage,
      appBar: AppBar(
        backgroundColor: palette.bgPage,
        elevation: 0,
        title: Text(tr('WebDAV 云同步')),
        systemOverlayStyle: AppTheme.overlayStyleOf(context),
      ),
      body: SafeArea(
        top: false,
        child: ContentFrame(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageH,
              AppSpacing.pageTop,
              AppSpacing.pageH,
              AppSpacing.sp24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SettingsCard(
                  title: tr('同步状态'),
                  subtitle: _lastSyncText == null
                      ? tr('尚未同步 · 仅手动操作时联网')
                      : tr('上次同步：{time}', {'time': _lastSyncText}),
                  children: <Widget>[
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : _testConnection,
                        icon: const Icon(
                          Icons.wifi_tethering,
                          size: AppIconSize.sm,
                        ),
                        label: Text(tr('测试连接')),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.cardGap),
                SettingsCard(
                  title: tr('服务器配置'),
                  subtitle: tr('地址填目录（不含文件名），密码只存系统安全存储'),
                  children: <Widget>[
                    TextField(
                      controller: _urlController,
                      keyboardType: TextInputType.url,
                      decoration: InputDecoration(
                        labelText: tr('WebDAV 地址'),
                        hintText: 'https://dav.example.com/zhixu',
                        border: OutlineInputBorder(
                          borderRadius: AppRadius.circular(
                            context,
                            AppRadiusToken.md,
                          ),
                        ),
                      ),
                      style: TextStyle(
                        fontSize: AppTypography.bodySm,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sp12),
                    TextField(
                      controller: _usernameController,
                      enableSuggestions: false,
                      autocorrect: false,
                      decoration: InputDecoration(
                        labelText: tr('用户名'),
                        border: OutlineInputBorder(
                          borderRadius: AppRadius.circular(
                            context,
                            AppRadiusToken.md,
                          ),
                        ),
                      ),
                      style: TextStyle(
                        fontSize: AppTypography.bodySm,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sp12),
                    TextField(
                      controller: _passwordController,
                      obscureText: _passwordObscured,
                      enableSuggestions: false,
                      autocorrect: false,
                      decoration: InputDecoration(
                        labelText: tr('WebDAV 密码'),
                        hintText: _hasPassword
                            ? tr('已保存，留空则不修改')
                            : tr('服务器密码'),
                        suffixIcon: IconButton(
                          tooltip: _passwordObscured
                              ? tr('显示密码')
                              : tr('隐藏密码'),
                          icon: Icon(
                            _passwordObscured
                                ? Icons.visibility_off
                                : Icons.visibility,
                            size: AppIconSize.md,
                          ),
                          onPressed: () => setState(
                            () => _passwordObscured = !_passwordObscured,
                          ),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: AppRadius.circular(
                            context,
                            AppRadiusToken.md,
                          ),
                        ),
                      ),
                      style: TextStyle(
                        fontSize: AppTypography.bodySm,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sp12),
                    TextField(
                      controller: _syncPasswordController,
                      obscureText: _syncPasswordObscured,
                      enableSuggestions: false,
                      autocorrect: false,
                      decoration: InputDecoration(
                        labelText: tr('同步密码'),
                        hintText: _hasSyncPassword
                            ? tr('已保存，留空则不修改')
                            : tr('至少 6 位，用于加密云端备份'),
                        suffixIcon: IconButton(
                          tooltip: _syncPasswordObscured
                              ? tr('显示密码')
                              : tr('隐藏密码'),
                          icon: Icon(
                            _syncPasswordObscured
                                ? Icons.visibility_off
                                : Icons.visibility,
                            size: AppIconSize.md,
                          ),
                          onPressed: () => setState(
                            () =>
                                _syncPasswordObscured = !_syncPasswordObscured,
                          ),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: AppRadius.circular(
                            context,
                            AppRadiusToken.md,
                          ),
                        ),
                      ),
                      style: TextStyle(
                        fontSize: AppTypography.bodySm,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sp12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : () => _saveConfig(),
                        icon: const Icon(
                          Icons.save_outlined,
                          size: AppIconSize.sm,
                        ),
                        label: Text(tr('保存配置')),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.cardGap),
                SettingsCard(
                  title: tr('云端备份'),
                  subtitle: tr('上传或恢复都会用同步密码加密 / 解密，云端不存明文'),
                  children: <Widget>[
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _busy ? null : _upload,
                        icon: _busy
                            ? const SizedBox(
                                width: AppIconSize.sm,
                                height: AppIconSize.sm,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.cloud_upload_outlined,
                                size: AppIconSize.sm,
                              ),
                        label: Text(tr('立即上传')),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sp12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : _restore,
                        icon: const Icon(
                          Icons.cloud_download_outlined,
                          size: AppIconSize.sm,
                        ),
                        label: Text(tr('从云端恢复')),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.cardGap),
                SettingsCard(
                  title: tr('说明'),
                  subtitle: tr(
                    '• 仅在你点击按钮时联网，不做后台自动同步\n'
                    '• 云端文件名固定为 zhixu_sync.zhixu，上传会覆盖旧文件\n'
                    '• 同步密码忘记后无法解密云端备份，请自行妥善保管\n'
                    '• WebDAV 密码与同步密码不进入备份 / CSV / PDF',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
