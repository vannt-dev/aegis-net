/// Every user-visible string in the app, in the four languages the settings
/// screen offers.
///
/// Only the dashboard and part of the settings screen used to go through here;
/// Rules, Analytics, Logs and the navigation bar were hardcoded English, so
/// switching language changed about a quarter of the app. The keys below cover
/// all six screens.
///
/// Placeholders: `%s` for a single value, `%1` / `%2` where a string takes two.
class AppStrings {
  static String lang = 'en';

  static final Map<String, Map<String, String>> _localizedValues = {
    'en': {
      // ---------------------------------------------------------- dashboard
      'app_title': 'AEGIS NET',
      'app_subtitle': 'Rust-Powered Privacy Guard',
      'protected': 'PROTECTED',
      'unprotected': 'UNPROTECTED',
      'paused': 'PAUSED',
      'tap_to_start': 'TAP TO START',
      'connecting': 'CONNECTING',
      'total_queries': 'Total Queries',
      'ads_blocked': 'Ads Blocked',
      'block_rate': 'Block Rate',
      'data_saved': 'Data Saved',
      'traffic_overview': 'Traffic & Latency',
      'pause': 'Pause',
      'resume_now': 'RESUME NOW',
      'rules_title': 'Filter Rules & Engine',
      'logs_title': 'Live Query Logs',
      'analytics_title': 'Detailed Analytics & Reports',
      'settings_title': 'Settings & Extensions',
      'theme_title': 'Cyberpunk Accent Color',
      'language_title': 'App Language',
      'export_json': 'EXPORT JSON',
      'speed_test': 'SPEED TEST',
      'export_logs': 'EXPORT LOGS (CSV)',
      'vpn_diagnostics': 'VPN DIAGNOSTICS',
      'vpn_err_consent_denied':
          'VPN permission was declined. Tap the power button again and choose OK.',
      'vpn_err_consent_unavailable':
          'This ROM did not show the VPN permission dialog. On Xiaomi/MIUI: Settings > Apps > AegisNet, enable "Autostart" and "Display pop-up windows while running in the background", then try again.',
      'vpn_err_not_established':
          'The system refused to create the VPN. On Xiaomi/MIUI: remove other VPN profiles under Settings > Connection & sharing > VPN, set AegisNet battery saver to "No restrictions", then try again.',
      'vpn_err_timeout':
          'Timed out waiting for the tunnel to start. Reopen the app and try again.',
      'vpn_err_generic': 'Could not start the VPN',
      'private_dns_title': 'Private DNS is bypassing AegisNet',
      'private_dns_body':
          'This device is set to a fixed Private DNS provider, so Android sends every lookup straight to it and AegisNet never sees them. Nothing is being filtered. Set Private DNS to "Automatic" or "Off" to restore blocking.',
      'private_dns_action': 'OPEN PRIVATE DNS SETTINGS',
      'desktop_proxy_title': 'Nothing is filtered yet',
      'desktop_proxy_ready':
          'Desktop cannot capture DNS on its own. AegisNet is answering queries on 127.0.0.1 — set that as your system DNS server and filtering starts.',
      'desktop_proxy_high_port':
          'Desktop cannot capture DNS on its own, and port 53 was unavailable, so AegisNet is on 127.0.0.1:%s. System DNS settings only accept an address without a port, so this cannot be used as your resolver — test it with: dig -p %s @127.0.0.1 example.com',

      // ------------------------------------------------------------- common
      'common_cancel': 'CANCEL',
      'common_close': 'CLOSE',
      'common_add': 'ADD',
      'common_restore': 'RESTORE',

      // ----------------------------------------------------------- app lock
      'lock_title': 'App lock (PIN)',
      'lock_desc':
          'Ask for a PIN when AegisNet opens or comes back after more than 30 seconds away, and before anything that weakens protection: turning it off or pausing it, allowing a domain, switching off a filter, letting an app skip the VPN, or restoring a backup.',
      'lock_enter_pin': 'Enter your PIN',
      'lock_new_pin': 'Choose a 4-6 digit PIN',
      'lock_confirm_pin': 'Enter the same PIN again',
      'lock_mismatch': 'The two PINs differ. Choose a PIN again.',
      'lock_wrong': 'Wrong PIN',
      'lock_wait': 'Too many wrong tries. Try again in %s s.',
      'lock_change': 'CHANGE PIN',
      'lock_enabled_msg': 'App lock is on.',
      'lock_key_delete': 'Delete digit',
      'lock_key_ok': 'Confirm PIN',
      'lock_disabled_msg': 'App lock is off.',
      'lock_changed_msg': 'PIN changed.',
      'lock_locked_title': 'AegisNet is locked',
      'lock_forgot':
          'Forgot the PIN? Clearing the app data in Android settings removes it, along with your rules and lists.',

      // --------------------------------------------------------- navigation
      'nav_dashboard': 'Dashboard',
      'nav_rules': 'Rules',
      'nav_logs': 'Logs',
      'nav_analytics': 'Analytics',
      'nav_settings': 'Settings',

      // ---------------------------------------------------------- analytics
      'analytics_top_blocked': 'Top Blocked Ad Networks',
      'analytics_no_blocked': 'No blocked queries yet',
      'analytics_top_requested': 'Top Requested Domains',
      'analytics_no_resolved': 'No resolved queries yet',
      'app_unknown': 'Unknown app',
      'app_system': 'Android system',
      'app_uid': 'UID %s',
      'app_block': 'Refuse every lookup from this app',
      'app_unblock': 'Allow this app\'s lookups again',
      'app_blocked_badge': 'Blocked',
      'app_blocked_notice':
          '%s can no longer look up addresses. Ones it looked up recently may keep working for a few minutes.',
      'app_unblocked_notice': '%s can look up addresses again.',
      'analytics_top_apps': 'Top apps',
      'analytics_no_apps': 'No app has made a query yet',
      'analytics_apps_need_android10':
          'Needs Android 10 or later to tell apps apart',
      'app_query_counts': '%total queries · %blocked blocked',
      'logs_filter_app': 'Filter by app',
      'logs_app_chip': 'App: %s',
      'analytics_recent_rate': 'Recent Query Rate',
      'analytics_no_traffic': 'No traffic recorded yet',

      // --------------------------------------------------------------- logs
      'logs_filter_hint': 'Filter domain logs...',
      'logs_chip_all': 'ALL LOGS',
      'logs_blocked': 'BLOCKED',
      'logs_allowed': 'ALLOWED',
      'logs_empty': 'No queries captured yet',
      'logs_empty_app':
          'No recent queries from this app — the log keeps the last 50',
      'logs_action_allow': 'Always allow this domain',
      'logs_action_allow_for': 'Allow for a while',
      'logs_allow_15m': '15 min',
      'logs_allow_1h': '1 hour',
      'logs_allow_1d': '1 day',
      'logs_allowed_until': 'Allowed until {time}. Tap to block again now',
      'logs_timed_allow_added': '{domain} is allowed until {time}.',
      'logs_timed_allow_stopped': '{domain} is blocked again.',
      'logs_action_unallow': 'Remove from the allow list',
      'logs_action_block': 'Always block this domain',
      'logs_action_unblock': 'Remove from the block list',
      'logs_action_copy': 'Copy the domain',
      'logs_allow_added': '{domain} is now always allowed.',
      'logs_block_added': '{domain} is now always blocked.',
      'logs_rule_removed': 'Removed the rule for {domain}.',
      'logs_copied': 'Copied {domain}.',
      'reason_ads': 'Blocked by the Ads filter',
      'reason_trackers': 'Blocked by the Trackers filter',
      'reason_malware': 'Blocked by the Malware filter',
      'reason_adult': 'Blocked by the Adult filter',
      'reason_custom_rule': 'Blocked by your block list',
      'reason_app': 'This app is blocked from looking anything up',
      'reason_bypass':
          'Blocked so apps cannot get around the filter (a public secure-DNS server)',
      'reason_safesearch':
          'Sent to the restricted version (SafeSearch or YouTube Restricted Mode)',
      'reason_custom_host': 'Answered by your custom host mapping',
      'reason_allowlist': 'Allowed by your allow list',
      'reason_temporary_allow': 'Allowed for a while',
      'reason_exception': 'Allowed by an exception in a filter list',
      'reason_builtin': 'built-in list',
      'reason_blocked': 'Blocked by your filters',
      'reason_none': 'Not on any block list',
      'reason_alias': 'Blocked: alias of %s',
      'reason_idn':
          'Blocked: international domain name (could imitate another site)',
      'settings_network_title': 'Networks to protect',
      'settings_network_desc':
          'Choose where filtering applies. On a network left out the tunnel stays on but lets DNS through unfiltered, and filtering comes back by itself on a network that is in. Telling Wi-Fi from mobile data needs no extra permission.',
      'network_scope_all': 'All networks',
      'network_scope_wifi': 'Wi-Fi only',
      'network_scope_mobile': 'Mobile data only',
      'settings_ssid_title': 'Skip these Wi-Fi networks',
      'settings_ssid_desc':
          'Protection does not apply on the Wi-Fi networks listed here, for example a home network that already filters. Android shows Wi-Fi names only to apps with location access, so turning this on asks for it. AegisNet uses it only to read the name of the Wi-Fi network you are on, never your location.',
      'ssid_hint': 'Wi-Fi name (exact, case matters)',
      'ssid_add_current': 'ADD CURRENT WI-FI',
      'ssid_current_unknown':
          'Could not read the name of the current Wi-Fi network.',
      'ssid_invalid': 'Not a valid Wi-Fi name, or it is already listed.',
      'ssid_denied':
          'Precise location access was not given, so Wi-Fi names cannot be read. The list is not used; the network choice above still applies.',
      'ssid_grant': 'ALLOW LOCATION',
      'ssid_background_note':
          'Location is allowed only while the app is in use, so a network\'s name is read when you open AegisNet on it; until then it counts as any Wi-Fi network. Choose "Allow all the time" for the list to work with the app closed.',
      'ssid_background_action': 'ALLOW ALL THE TIME',
      'ssid_location_off':
          'Location is turned off on this device, so Wi-Fi names cannot be read. The list is not used until it is turned on.',
      'network_idle_title': 'Not filtering on this network',
      'network_idle_body':
          'You chose not to protect this network (Settings > Networks to protect). AegisNet filters again by itself on a network that is in.',
      'settings_idn_title': 'Block look-alike international domains',
      'settings_idn_desc':
          'Phishing sites can use letters from other alphabets to imitate a real address, such as a Cyrillic "а" in place of a Latin "a". When this is on, AegisNet blocks every domain name with letters beyond plain a-z, accented letters included (in technical form, any name with a part starting "xn--"). Domains on your allow list still work. Leave it off if you visit sites whose addresses use such letters.',
      'settings_youtube_title': 'YouTube Restricted Mode',
      'settings_youtube_desc':
          'Hides videos and comments that may be inappropriate on YouTube, in the browser and in the YouTube app, for everyone using this device. Strict hides more than Moderate. While it is on here, a signed-in account cannot turn it off. Some videos you expect may be hidden. A change can take a few minutes to show while apps still remember the old answer.',
      'settings_youtube_off': 'Off',
      'settings_youtube_moderate': 'Moderate',
      'settings_youtube_strict': 'Strict',
      'settings_cname_title':
          'Block trackers hidden behind a site\'s own address',
      'settings_cname_desc':
          'Some sites run trackers under their own domain name, pointed at a tracking company. AegisNet blocks those too. A domain you allow is never blocked this way; turn this off if a site stops working.',
      'automation_title': 'Allow automation apps',
      'automation_desc':
          'Lets apps such as Tasker, MacroDroid or Automate turn protection on or off, pause it and read its status, while this is on. Only the apps on the list below are listened to. Android names the sending app only from Android 14 and only when that app shares it; an app that just names itself can only turn protection on. With the app lock on, they can only turn protection on.',
      'automation_reference': 'Intent reference',
      'automation_copy': 'Copy',
      'automation_copied': 'Intent reference copied',
      'automation_apps_title': 'Allowed apps',
      'automation_apps_empty':
          'No app yet: commands from every app are ignored.',
      'automation_app_hint': 'Package name, e.g. net.dinglisch.android.taskerm',
      'automation_app_pick': 'Pick an installed app',
      'automation_app_invalid': 'That is not a package name',
      'test_domain_title': 'Test a domain',
      'test_domain_hint': 'e.g. ads.example.com',
      'test_domain_run': 'TEST',
      'history_title': 'Last 30 Days',
      'history_empty':
          'Nothing recorded yet. Each day\'s queries and blocks are kept here for 30 days, even after the app or the phone restarts.',
      'history_allowed': 'Allowed',
      'history_blocked': 'Blocked',
      'history_top': 'Most blocked: %s',
      'history_today': 'Today',
      'history_counts': '%total queries · %blocked blocked',
      'test_domain_blocked': 'Would be blocked',
      'test_domain_allowed': 'Would not be blocked',
      'test_domain_invalid': 'Enter a domain name, like example.com',
      'test_domain_note':
          'Checked against the rules on this device. Nothing is sent to the network.',
      'logs_csv_copied': 'Copied {count} log entries to the clipboard as CSV.',

      // -------------------------------------------------------------- rules
      'rules_synced_count': 'Successfully synced %s active ad-blocking rules!',
      'rules_synced': 'Synced filter lists with active engine.',
      'rules_add_url_title': 'Add Custom Blocklist URL',
      'rules_list_name_hint': 'List Name (e.g. OISD Basic)',
      'rules_enter_name_url': 'Enter a name and an http(s) URL',
      'rules_custom_desc': 'User custom filter list',
      'rules_already_subscribed': 'That list is already subscribed',
      'rules_add_list': 'ADD LIST',
      'rules_sync_tooltip': 'Sync Live Rules',
      'rules_tab_presets': 'Filter Presets',
      'rules_tab_custom': 'Custom Rules',
      'rules_tab_hosts': 'Local DNS Hosts',
      'rules_subscribe': 'Subscribe to Filter Lists',
      'rules_add_url': 'ADD URL',
      'rules_import_file': 'IMPORT FILE',
      'rules_import_desc': 'Imported from a file: %s domains',
      'rules_import_default_name': 'Imported list',
      'rules_import_added': 'Added %1 domains (%2 lines skipped or repeated)',
      'rules_import_empty':
          'No domains found. Pick a hosts file or a list with one domain per line.',
      'rules_import_duplicate': 'That list is already imported',
      'rules_import_failed': 'Could not import that file',
      'rules_import_too_large':
          'That file is too large to be a blocklist (over 32 MB)',
      'rules_import_remove': 'Remove imported list',
      'rules_add_domain': 'Add Custom Domain Rule',
      'rules_domain_hint': 'e.g. example.com',
      'rules_allow': 'ALLOW',
      'rules_block': 'BLOCK',
      'rules_whitelist_title': 'Custom Whitelist (Always Allowed)',
      'rules_no_whitelist': 'No custom whitelisted domains',
      'rules_hosts_desc':
          'Override DNS resolution locally without remote server lookup.',
      'rules_host_domain_hint': 'Domain (e.g. myrouter.local)',
      'rules_host_ip_hint': 'IP (192.168.1.1)',
      'rules_enter_domain_map': 'Enter a domain to map',
      'rules_map': 'MAP',
      'rules_active_mappings': 'Active Custom Mappings',
      'rules_no_mappings': 'No custom host mappings defined',

      // ----------------------------------------------------------- settings
      'settings_measuring': 'Measuring DNS Latency...',
      'settings_fastest': 'FASTEST',
      'settings_upstream': 'Upstream DNS Resolver',
      'dns_cloudflare_desc': 'Fastest privacy-focused resolver',
      'dns_google_desc': 'High reliability global resolver',
      'dns_adguard_desc': 'Upstream ad-blocking DNS',
      'dns_quad9_desc': 'Malware protection & threat blocking',
      'settings_doh_hint':
          'Custom resolver: https://dns.nextdns.io/xxxxxx or tls://1.1.1.1',
      'settings_upstream_saved': 'Custom resolver saved.',
      'settings_upstream_invalid':
          'Not a usable resolver. Enter an https:// DoH URL, or a tls:// or quic:// target written host[:port][#name].',
      'settings_split_title': 'App-by-App Split Tunneling (Bypass VPN)',
      'settings_split_desc':
          'Selected apps will bypass Aegis Local VPN and connect directly.',
      'settings_pkg_hint': 'Package name (e.g. com.example.app)',
      'settings_new_apps_title': 'New apps',
      'settings_new_apps_desc':
          'What happens to an app installed while protection is on. Android '
              'tells AegisNet only about apps with a launcher icon.',
      'settings_new_apps_filter': 'Filter (as before)',
      'settings_new_apps_exclude': 'Leave out of the VPN',
      'settings_new_apps_block': 'Block its lookups',
      'settings_new_apps_notify': 'Notify me about every new app',
      'settings_new_apps_notify_desc':
          'An app left out or blocked always comes with a notification; its '
              'buttons change the choice.',
      'new_app_notice_title': 'New app: %s',
      'new_app_notice_filter': 'Its lookups go through the filter.',
      'new_app_notice_exclude': 'Left out of the VPN, so it is not filtered.',
      'new_app_notice_block': 'Its lookups are blocked.',
      'new_app_notice_action_filter': 'Filter',
      'new_app_notice_action_exclude': 'Leave out',
      'new_app_notice_action_block': 'Block',
      'new_app_notice_channel': 'New apps',
      'settings_intercept_title': 'Stop apps from bypassing the filter',
      'settings_intercept_desc':
          'Catches DNS sent straight to Google, Cloudflare, Quad9 and other public resolvers, and blocks their encrypted DNS so apps fall back to the filtered one. Turn off if an app pings 8.8.8.8 to check the connection or needs its own DNS-over-HTTPS.',
      'settings_intercept_desc_names_only':
          'Blocks the encrypted-DNS servers of Google, Cloudflare, Quad9 and others by name, so apps fall back to the filtered DNS.',
      'settings_applying': 'Applying…',
      'settings_schedule_title': 'Scheduled Parental Controls',
      'settings_schedule_desc':
          'Enforces Adult content filtering from %1 to %2, then restores your own setting.',
      'settings_licences': 'Open source licences',
      'settings_backup_title': 'Configuration Backup & Restore',
      'settings_backup_json': 'BACKUP JSON',
      'settings_exported_title': 'Exported Configuration JSON',
      'settings_restore_json': 'RESTORE JSON',
      'settings_paste_title': 'Paste Configuration JSON',
      'settings_paste_hint': 'Paste JSON here...',
      'settings_restored_ok': 'Config restored successfully!',
      'settings_invalid_json': 'Invalid JSON config format',
      'settings_ios_profile': 'Install iOS Encrypted DNS Profile',
      'settings_profile_ok':
          'Profile generated! Review & Install in iOS Settings > Profile Downloaded.',
      'settings_profile_failed': 'Failed to generate profile.',
      'count_blocked': '%s blocked',
      'count_queries': '%s queries',
      'benchmark_results': '⚡ DNS Benchmark Results',

      // ------------------------------------------------ filter list metadata
      'src_adguard_dns_name': 'AdGuard DNS Filter',
      'src_adguard_dns_desc':
          'Official AdGuard DNS filter for mobile apps and trackers.',
      'src_stevenblack_name': 'StevenBlack Unified Hosts',
      'src_stevenblack_desc':
          'Consolidated host file blocking adservers and malware.',
      'src_pgl_yoyo_name': "Peter Lowe's Ad and Tracking Server List",
      'src_pgl_yoyo_desc':
          'Hand-curated ad and tracking servers. Small, low false positives.',
      'src_oisd_small_name': 'OISD Small',
      'src_oisd_small_desc':
          'Curated aggregate of ad and tracking domains, tuned to avoid breaking sites.',
      'src_urlhaus_name': 'URLhaus Malware Hosts',
      'src_urlhaus_desc':
          'abuse.ch URLhaus hosts serving malware, as listed by the malware-filter project.',
      'src_hagezi_multi_name': 'HaGeZi Multi NORMAL',
      'src_hagezi_multi_desc':
          'Large all-round list of ad, tracking and other unwanted domains. Blocks more; adds about 6 MB of memory.',
      'src_stevenblack_porn_name': 'StevenBlack Adult Hosts',
      'src_stevenblack_porn_desc':
          'Adult sites only. Enable to make the Adult filter do anything; adds about 4 MB of memory.',
      'samples_none': 'No samples yet',
      'samples_last': 'Last %s samples',
    },
    'vi': {
      // ---------------------------------------------------------- dashboard
      'app_title': 'AEGIS NET',
      'app_subtitle': 'Tường lửa Bảo mật nhân Rust',
      'protected': 'ĐÃ BẢO VỆ',
      'unprotected': 'CHƯA BẢO VỆ',
      'paused': 'TẠM DỪNG',
      'tap_to_start': 'BẤM ĐỂ BẬT',
      'connecting': 'ĐANG KẾT NỐI',
      'total_queries': 'Tổng Truy Vấn',
      'ads_blocked': 'Quảng Cáo Đã Chặn',
      'block_rate': 'Tỷ Lệ Chặn',
      'data_saved': 'Dung Lượng Tiết Kiệm',
      'traffic_overview': 'Lưu Lượng & Độ Trễ',
      'pause': 'Tạm dừng',
      'resume_now': 'BẬT LẠI NGAY',
      'rules_title': 'Quy Tắc & Bộ Lọc',
      'logs_title': 'Nhật Ký Truy Vấn Live',
      'analytics_title': 'Báo Cáo & Thống Kê Chi Tiết',
      'settings_title': 'Cài Đặt & Tiện Ích',
      'theme_title': 'Tông Màu Cyberpunk Neon',
      'language_title': 'Ngôn Ngữ Ứng Dụng',
      'export_json': 'XUẤT FILE JSON',
      'speed_test': 'ĐO TỐC ĐỘ DNS',
      'export_logs': 'XUẤT LOGS (CSV)',
      'vpn_diagnostics': 'CHẨN ĐOÁN VPN',
      'vpn_err_consent_denied':
          'Bạn đã từ chối quyền VPN. Bấm nút nguồn lần nữa và chọn "OK".',
      'vpn_err_consent_unavailable':
          'Máy không hiện hộp thoại cấp quyền VPN. Trên Xiaomi/MIUI: Cài đặt > Ứng dụng > AegisNet, bật "Tự khởi động" và "Hiển thị cửa sổ pop-up khi chạy nền", rồi thử lại.',
      'vpn_err_not_established':
          'Hệ thống từ chối tạo VPN. Trên Xiaomi/MIUI: xoá các hồ sơ VPN khác trong Cài đặt > Kết nối & chia sẻ > VPN, đặt tiết kiệm pin của AegisNet thành "Không giới hạn", rồi thử lại.',
      'vpn_err_timeout':
          'Hết thời gian chờ khởi động VPN. Hãy mở lại ứng dụng và thử lại.',
      'vpn_err_generic': 'Không bật được VPN',
      'private_dns_title': 'Private DNS đang đi vòng qua AegisNet',
      'private_dns_body':
          'Máy đang đặt Private DNS cố định nên Android gửi thẳng mọi truy vấn tới nhà cung cấp đó, AegisNet không nhìn thấy gì. Hiện không có gì được lọc. Hãy đổi Private DNS sang "Tự động" hoặc "Tắt" để chặn hoạt động trở lại.',
      'private_dns_action': 'MỞ CÀI ĐẶT PRIVATE DNS',
      'desktop_proxy_title': 'Chưa lọc được gì',
      'desktop_proxy_ready':
          'Máy tính không tự chặn được DNS. AegisNet đang trả lời truy vấn ở 127.0.0.1 — hãy đặt địa chỉ này làm DNS hệ thống thì việc lọc mới bắt đầu.',
      'desktop_proxy_high_port':
          'Máy tính không tự chặn được DNS, và cổng 53 đang bận nên AegisNet nằm ở 127.0.0.1:%s. Cài đặt DNS hệ thống chỉ nhận địa chỉ không kèm cổng, nên không dùng làm resolver được — thử bằng: dig -p %s @127.0.0.1 example.com',

      // ------------------------------------------------------------- common
      'common_cancel': 'HUỶ',
      'common_close': 'ĐÓNG',
      'common_add': 'THÊM',
      'common_restore': 'KHÔI PHỤC',

      // ----------------------------------------------------------- app lock
      'lock_title': 'Khóa ứng dụng (PIN)',
      'lock_desc':
          'Hỏi mã PIN khi mở AegisNet hoặc quay lại sau hơn 30 giây, và trước mọi thao tác làm yếu bảo vệ: tắt hoặc tạm dừng, cho phép một tên miền, tắt một bộ lọc, cho ứng dụng đi ngoài VPN, hay khôi phục bản sao lưu.',
      'lock_enter_pin': 'Nhập mã PIN',
      'lock_new_pin': 'Chọn mã PIN 4-6 chữ số',
      'lock_confirm_pin': 'Nhập lại mã PIN đó',
      'lock_mismatch': 'Hai mã PIN không khớp. Hãy chọn lại.',
      'lock_wrong': 'Sai mã PIN',
      'lock_wait': 'Sai quá nhiều lần. Thử lại sau %s giây.',
      'lock_change': 'ĐỔI MÃ PIN',
      'lock_enabled_msg': 'Đã bật khóa ứng dụng.',
      'lock_key_delete': 'Xóa chữ số',
      'lock_key_ok': 'Xác nhận PIN',
      'lock_disabled_msg': 'Đã tắt khóa ứng dụng.',
      'lock_changed_msg': 'Đã đổi mã PIN.',
      'lock_locked_title': 'AegisNet đang khóa',
      'lock_forgot':
          'Quên mã PIN? Xóa dữ liệu ứng dụng trong cài đặt Android sẽ gỡ mã, kèm theo các luật và danh sách của bạn.',

      // --------------------------------------------------------- navigation
      'nav_dashboard': 'Tổng quan',
      'nav_rules': 'Quy tắc',
      'nav_logs': 'Nhật ký',
      'nav_analytics': 'Thống kê',
      'nav_settings': 'Cài đặt',

      // ---------------------------------------------------------- analytics
      'analytics_top_blocked': 'Mạng Quảng Cáo Bị Chặn Nhiều Nhất',
      'analytics_no_blocked': 'Chưa có truy vấn nào bị chặn',
      'analytics_top_requested': 'Tên Miền Được Truy Vấn Nhiều Nhất',
      'analytics_no_resolved': 'Chưa có truy vấn nào được phân giải',
      'app_unknown': 'Không rõ ứng dụng',
      'app_system': 'Hệ thống Android',
      'app_uid': 'UID %s',
      'app_block': 'Từ chối mọi truy vấn của ứng dụng này',
      'app_unblock': 'Cho phép ứng dụng này truy vấn lại',
      'app_blocked_badge': 'Đã chặn',
      'app_blocked_notice':
          '%s không còn tra cứu được địa chỉ nào. Những địa chỉ vừa tra cứu có thể vẫn dùng được thêm vài phút.',
      'app_unblocked_notice': '%s đã tra cứu địa chỉ lại được.',
      'analytics_top_apps': 'Ứng dụng truy vấn nhiều nhất',
      'analytics_no_apps': 'Chưa có ứng dụng nào truy vấn',
      'analytics_apps_need_android10':
          'Cần Android 10 trở lên để phân biệt ứng dụng',
      'app_query_counts': '%total truy vấn · %blocked bị chặn',
      'logs_filter_app': 'Lọc theo ứng dụng',
      'logs_app_chip': 'Ứng dụng: %s',
      'analytics_recent_rate': 'Tốc Độ Truy Vấn Gần Đây',
      'analytics_no_traffic': 'Chưa ghi nhận lưu lượng nào',

      // --------------------------------------------------------------- logs
      'logs_filter_hint': 'Lọc theo tên miền...',
      'logs_chip_all': 'TẤT CẢ',
      'logs_blocked': 'ĐÃ CHẶN',
      'logs_allowed': 'CHO QUA',
      'logs_empty': 'Chưa ghi nhận truy vấn nào',
      'logs_empty_app':
          'Ứng dụng này chưa có truy vấn gần đây — nhật ký chỉ giữ 50 dòng mới nhất',
      'logs_action_allow': 'Luôn cho phép tên miền này',
      'logs_action_allow_for': 'Cho phép trong một lúc',
      'logs_allow_15m': '15 phút',
      'logs_allow_1h': '1 giờ',
      'logs_allow_1d': '1 ngày',
      'logs_allowed_until': 'Đang cho phép đến {time}. Chạm để chặn lại ngay',
      'logs_timed_allow_added': 'Cho phép {domain} đến {time}.',
      'logs_timed_allow_stopped': 'Đã chặn lại {domain}.',
      'logs_action_unallow': 'Xoá khỏi danh sách cho phép',
      'logs_action_block': 'Luôn chặn tên miền này',
      'logs_action_unblock': 'Xoá khỏi danh sách chặn',
      'logs_action_copy': 'Sao chép tên miền',
      'logs_allow_added': 'Từ giờ luôn cho phép {domain}.',
      'logs_block_added': 'Từ giờ luôn chặn {domain}.',
      'logs_rule_removed': 'Đã xoá quy tắc cho {domain}.',
      'logs_copied': 'Đã sao chép {domain}.',
      'reason_ads': 'Bị chặn bởi bộ lọc Quảng cáo',
      'reason_trackers': 'Bị chặn bởi bộ lọc Theo dõi',
      'reason_malware': 'Bị chặn bởi bộ lọc Mã độc',
      'reason_adult': 'Bị chặn bởi bộ lọc Người lớn',
      'reason_custom_rule': 'Bị chặn bởi danh sách chặn của bạn',
      'reason_app': 'Ứng dụng này bị chặn mọi truy vấn tên miền',
      'reason_bypass':
          'Bị chặn để ứng dụng không lách được bộ lọc (máy chủ DNS bảo mật công cộng)',
      'reason_safesearch':
          'Chuyển sang bản bị hạn chế (SafeSearch hoặc Chế độ hạn chế của YouTube)',
      'reason_custom_host': 'Trả lời theo ánh xạ máy chủ tùy chỉnh của bạn',
      'reason_allowlist': 'Được cho phép bởi danh sách cho phép của bạn',
      'reason_temporary_allow': 'Được cho phép tạm thời',
      'reason_exception': 'Được cho phép bởi một ngoại lệ trong danh sách lọc',
      'reason_builtin': 'danh sách có sẵn',
      'reason_blocked': 'Bị chặn bởi bộ lọc của bạn',
      'reason_none': 'Không nằm trong danh sách chặn nào',
      'reason_alias': 'Bị chặn: bí danh của %s',
      'reason_idn': 'Bị chặn: tên miền quốc tế (có thể giả mạo trang khác)',
      'settings_network_title': 'Mạng được bảo vệ',
      'settings_network_desc':
          'Chọn nơi bộ lọc hoạt động. Trên mạng bị loại ra, đường hầm vẫn bật nhưng cho DNS đi qua không lọc, và tự lọc lại khi sang mạng được chọn. Phân biệt Wi-Fi với dữ liệu di động không cần thêm quyền nào.',
      'network_scope_all': 'Mọi mạng',
      'network_scope_wifi': 'Chỉ Wi-Fi',
      'network_scope_mobile': 'Chỉ dữ liệu di động',
      'settings_ssid_title': 'Bỏ qua các mạng Wi-Fi này',
      'settings_ssid_desc':
          'Không bảo vệ trên các mạng Wi-Fi có trong danh sách, ví dụ mạng ở nhà đã tự lọc. Android chỉ cho ứng dụng có quyền vị trí đọc tên Wi-Fi, nên bật mục này sẽ xin quyền đó. AegisNet chỉ dùng nó để đọc tên mạng Wi-Fi bạn đang dùng, không bao giờ đọc vị trí của bạn.',
      'ssid_hint': 'Tên Wi-Fi (chính xác, phân biệt hoa thường)',
      'ssid_add_current': 'THÊM WI-FI HIỆN TẠI',
      'ssid_current_unknown': 'Không đọc được tên mạng Wi-Fi hiện tại.',
      'ssid_invalid': 'Tên Wi-Fi không hợp lệ hoặc đã có trong danh sách.',
      'ssid_denied':
          'Chưa được cấp quyền vị trí chính xác nên không đọc được tên Wi-Fi. Danh sách không được dùng; lựa chọn mạng ở trên vẫn áp dụng.',
      'ssid_grant': 'CHO PHÉP VỊ TRÍ',
      'ssid_background_note':
          'Vị trí chỉ được phép khi đang dùng ứng dụng, nên tên mạng được đọc khi bạn mở AegisNet trên mạng đó; trước lúc ấy nó được coi như mọi mạng Wi-Fi khác. Chọn "Luôn cho phép" để danh sách hoạt động cả khi ứng dụng đã đóng.',
      'ssid_background_action': 'LUÔN CHO PHÉP',
      'ssid_location_off':
          'Vị trí đang tắt trên thiết bị nên không đọc được tên Wi-Fi. Danh sách không được dùng cho đến khi bật lại.',
      'network_idle_title': 'Không lọc trên mạng này',
      'network_idle_body':
          'Bạn đã chọn không bảo vệ mạng này (Cài đặt > Mạng được bảo vệ). AegisNet tự lọc lại khi sang mạng được chọn.',
      'settings_idn_title': 'Chặn tên miền quốc tế dễ bị giả mạo',
      'settings_idn_desc':
          'Trang lừa đảo có thể dùng chữ cái của bảng chữ khác để giả một địa chỉ thật, ví dụ chữ "а" Kirin thay cho chữ "a" Latinh. Khi bật, AegisNet chặn mọi tên miền có chữ ngoài a-z thông thường, kể cả chữ có dấu (ở dạng kỹ thuật là mọi tên có một phần bắt đầu bằng "xn--"). Tên miền trong danh sách cho phép của bạn vẫn dùng được. Hãy để tắt nếu bạn hay vào các trang có địa chỉ dùng những chữ như vậy (kể cả tên miền tiếng Việt có dấu).',
      'settings_youtube_title': 'Chế độ hạn chế của YouTube',
      'settings_youtube_desc':
          'Ẩn video và bình luận có thể không phù hợp trên YouTube, cả trong trình duyệt lẫn ứng dụng YouTube, cho mọi người dùng thiết bị này. Mức Nghiêm ngặt ẩn nhiều hơn mức Vừa phải. Khi đang bật ở đây, tài khoản đã đăng nhập không tự tắt được. Một số video bạn muốn xem có thể bị ẩn. Thay đổi có thể mất vài phút mới có hiệu lực, trong lúc các ứng dụng còn nhớ kết quả cũ.',
      'settings_youtube_off': 'Tắt',
      'settings_youtube_moderate': 'Vừa phải',
      'settings_youtube_strict': 'Nghiêm ngặt',
      'settings_cname_title':
          'Chặn trình theo dõi núp dưới địa chỉ của chính trang web',
      'settings_cname_desc':
          'Một số trang chạy trình theo dõi dưới tên miền của chính họ, trỏ tới một công ty theo dõi. AegisNet chặn cả những trình theo dõi này. Tên miền bạn đã cho phép sẽ không bao giờ bị chặn theo cách này; hãy tắt nếu một trang web ngừng hoạt động.',
      'automation_title': 'Cho phép ứng dụng tự động hoá',
      'automation_desc':
          'Cho các ứng dụng như Tasker, MacroDroid hay Automate bật, tắt, tạm dừng bảo vệ và đọc trạng thái khi mục này đang bật. Chỉ nhận lệnh từ các ứng dụng trong danh sách bên dưới. Android chỉ cho biết ứng dụng gửi từ Android 14 và khi ứng dụng đó đồng ý chia sẻ; ứng dụng chỉ tự xưng tên thì chỉ được bật bảo vệ. Khi bật khoá ứng dụng, chúng chỉ có thể bật bảo vệ.',
      'automation_reference': 'Tham chiếu intent',
      'automation_copy': 'Sao chép',
      'automation_copied': 'Đã sao chép tham chiếu intent',
      'automation_apps_title': 'Ứng dụng được phép',
      'automation_apps_empty':
          'Chưa có ứng dụng nào: lệnh từ mọi ứng dụng đều bị bỏ qua.',
      'automation_app_hint': 'Tên gói, vd. net.dinglisch.android.taskerm',
      'automation_app_pick': 'Chọn ứng dụng đã cài',
      'automation_app_invalid': 'Đây không phải tên gói',
      'test_domain_title': 'Kiểm tra tên miền',
      'test_domain_hint': 'vd. ads.example.com',
      'test_domain_run': 'KIỂM TRA',
      'history_title': '30 Ngày Qua',
      'history_empty':
          'Chưa có gì được ghi lại. Số truy vấn và số lần chặn mỗi ngày được giữ ở đây trong 30 ngày, kể cả khi ứng dụng hoặc điện thoại khởi động lại.',
      'history_allowed': 'Cho phép',
      'history_blocked': 'Bị chặn',
      'history_top': 'Bị chặn nhiều nhất: %s',
      'history_today': 'Hôm nay',
      'history_counts': '%total truy vấn · %blocked bị chặn',
      'test_domain_blocked': 'Sẽ bị chặn',
      'test_domain_allowed': 'Sẽ không bị chặn',
      'test_domain_invalid': 'Nhập một tên miền, ví dụ example.com',
      'test_domain_note':
          'Kiểm tra theo quy tắc trên thiết bị này. Không gửi gì ra mạng.',
      'logs_csv_copied': 'Đã sao chép {count} dòng log dạng CSV vào clipboard.',

      // -------------------------------------------------------------- rules
      'rules_synced_count': 'Đã đồng bộ %s quy tắc chặn quảng cáo!',
      'rules_synced': 'Đã đồng bộ danh sách lọc với engine.',
      'rules_add_url_title': 'Thêm URL Danh Sách Chặn',
      'rules_list_name_hint': 'Tên danh sách (vd: OISD Basic)',
      'rules_enter_name_url': 'Nhập tên và một URL http(s)',
      'rules_custom_desc': 'Danh sách lọc tự thêm',
      'rules_already_subscribed': 'Danh sách này đã được đăng ký',
      'rules_add_list': 'THÊM DANH SÁCH',
      'rules_sync_tooltip': 'Đồng bộ quy tắc',
      // Kept short: three tabs share the width and the longer wording clipped.
      'rules_tab_presets': 'Có sẵn',
      'rules_tab_custom': 'Quy tắc riêng',
      'rules_tab_hosts': 'DNS nội bộ',
      'rules_subscribe': 'Đăng Ký Danh Sách Lọc',
      'rules_add_url': 'THÊM URL',
      'rules_import_file': 'NHẬP TỆP',
      'rules_import_desc': 'Nhập từ tệp: %s tên miền',
      'rules_import_default_name': 'Danh sách đã nhập',
      'rules_import_added':
          'Đã thêm %1 tên miền (%2 dòng bị bỏ qua hoặc trùng)',
      'rules_import_empty':
          'Không tìm thấy tên miền nào. Hãy chọn tệp hosts hoặc danh sách mỗi dòng một tên miền.',
      'rules_import_duplicate': 'Danh sách này đã được nhập',
      'rules_import_failed': 'Không nhập được tệp này',
      'rules_import_too_large': 'Tệp quá lớn để là danh sách chặn (trên 32 MB)',
      'rules_import_remove': 'Xóa danh sách đã nhập',
      'rules_add_domain': 'Thêm Quy Tắc Tên Miền',
      'rules_domain_hint': 'vd: example.com',
      'rules_allow': 'CHO PHÉP',
      'rules_block': 'CHẶN',
      'rules_whitelist_title': 'Danh Sách Cho Phép (Luôn Bỏ Qua)',
      'rules_no_whitelist': 'Chưa có tên miền nào được cho phép',
      'rules_hosts_desc':
          'Ghi đè phân giải DNS ngay tại máy, không hỏi máy chủ từ xa.',
      'rules_host_domain_hint': 'Tên miền (vd: myrouter.local)',
      'rules_host_ip_hint': 'IP (192.168.1.1)',
      'rules_enter_domain_map': 'Nhập tên miền cần ánh xạ',
      'rules_map': 'ÁNH XẠ',
      'rules_active_mappings': 'Ánh Xạ Đang Hoạt Động',
      'rules_no_mappings': 'Chưa định nghĩa ánh xạ nào',

      // ----------------------------------------------------------- settings
      'settings_measuring': 'Đang đo độ trễ DNS...',
      'settings_fastest': 'NHANH NHẤT',
      'settings_upstream': 'Máy Chủ DNS Đầu Nguồn',
      'dns_cloudflare_desc': 'Nhanh nhất, chú trọng riêng tư',
      'dns_google_desc': 'Ổn định cao trên toàn cầu',
      'dns_adguard_desc': 'DNS chặn quảng cáo từ đầu nguồn',
      'dns_quad9_desc': 'Chặn mã độc và các mối đe doạ',
      'settings_doh_hint':
          'Máy chủ tự chọn: https://dns.nextdns.io/xxxxxx hoặc tls://1.1.1.1',
      'settings_upstream_saved': 'Đã lưu máy chủ DNS tự chọn.',
      'settings_upstream_invalid':
          'Máy chủ không hợp lệ. Nhập URL DoH dạng https://, hoặc địa chỉ tls:// hay quic:// viết theo dạng host[:port][#name].',
      'settings_split_title': 'Chia Đường Truyền Theo Ứng Dụng (Bỏ Qua VPN)',
      'settings_split_desc':
          'Ứng dụng được chọn sẽ không đi qua VPN của Aegis mà kết nối thẳng.',
      'settings_pkg_hint': 'Tên package (vd: com.example.app)',
      'settings_new_apps_title': 'Ứng dụng mới',
      'settings_new_apps_desc':
          'Xử lý thế nào với ứng dụng được cài khi đang bật bảo vệ. Android '
              'chỉ báo cho AegisNet các ứng dụng có biểu tượng trên màn hình chính.',
      'settings_new_apps_filter': 'Lọc (như trước)',
      'settings_new_apps_exclude': 'Bỏ ra khỏi VPN',
      'settings_new_apps_block': 'Chặn truy vấn của nó',
      'settings_new_apps_notify': 'Báo cho tôi mỗi ứng dụng mới',
      'settings_new_apps_notify_desc':
          'Ứng dụng bị bỏ ra hoặc bị chặn luôn có thông báo; các nút trong '
              'thông báo đổi lựa chọn.',
      'new_app_notice_title': 'Ứng dụng mới: %s',
      'new_app_notice_filter': 'Truy vấn của nó đi qua bộ lọc.',
      'new_app_notice_exclude': 'Đã bỏ ra khỏi VPN nên không được lọc.',
      'new_app_notice_block': 'Truy vấn của nó bị chặn.',
      'new_app_notice_action_filter': 'Lọc',
      'new_app_notice_action_exclude': 'Bỏ ra',
      'new_app_notice_action_block': 'Chặn',
      'new_app_notice_channel': 'Ứng dụng mới',
      'settings_intercept_title': 'Chặn ứng dụng lách bộ lọc',
      'settings_intercept_desc':
          'Bắt truy vấn gửi thẳng tới Google, Cloudflare, Quad9 và các resolver công khai khác, chặn DNS mã hóa của chúng để ứng dụng quay về DNS đã lọc. Tắt đi nếu có ứng dụng ping 8.8.8.8 để kiểm tra mạng hoặc cần DNS-over-HTTPS riêng.',
      'settings_intercept_desc_names_only':
          'Chặn theo tên các máy chủ DNS mã hóa của Google, Cloudflare, Quad9… để ứng dụng quay về DNS đã lọc.',
      'settings_applying': 'Đang áp dụng…',
      'settings_schedule_title': 'Hẹn Giờ Kiểm Soát Trẻ Em',
      'settings_schedule_desc':
          'Bật lọc nội dung người lớn từ %1 đến %2, sau đó trả lại thiết lập của bạn.',
      'settings_licences': 'Giấy phép mã nguồn mở',
      'settings_backup_title': 'Sao Lưu & Khôi Phục Cấu Hình',
      'settings_backup_json': 'SAO LƯU JSON',
      'settings_exported_title': 'JSON Cấu Hình Đã Xuất',
      'settings_restore_json': 'KHÔI PHỤC JSON',
      'settings_paste_title': 'Dán JSON Cấu Hình',
      'settings_paste_hint': 'Dán JSON vào đây...',
      'settings_restored_ok': 'Đã khôi phục cấu hình!',
      'settings_invalid_json': 'JSON cấu hình không hợp lệ',
      'settings_ios_profile': 'Cài Hồ Sơ DNS Mã Hoá cho iOS',
      'settings_profile_ok':
          'Đã tạo hồ sơ! Vào Cài đặt iOS > Đã tải hồ sơ để xem lại và cài đặt.',
      'settings_profile_failed': 'Không tạo được hồ sơ.',
      'count_blocked': 'đã chặn %s',
      'count_queries': '%s truy vấn',
      'benchmark_results': '⚡ Kết Quả Đo Tốc Độ DNS',

      // ------------------------------------------------ filter list metadata
      'src_adguard_dns_name': 'Bộ lọc AdGuard DNS',
      'src_adguard_dns_desc':
          'Bộ lọc DNS chính thức của AdGuard cho ứng dụng di động và trình theo dõi.',
      'src_stevenblack_name': 'StevenBlack Unified Hosts',
      'src_stevenblack_desc':
          'Tệp hosts tổng hợp, chặn máy chủ quảng cáo và mã độc.',
      'src_pgl_yoyo_name': 'Danh sách máy chủ quảng cáo của Peter Lowe',
      'src_pgl_yoyo_desc': 'Chọn lọc thủ công. Nhỏ gọn, ít chặn nhầm.',
      'src_oisd_small_name': 'OISD Small',
      'src_oisd_small_desc':
          'Tổng hợp có chọn lọc các tên miền quảng cáo và theo dõi, hạn chế làm hỏng trang web.',
      'src_urlhaus_name': 'URLhaus — Máy chủ phát tán mã độc',
      'src_urlhaus_desc':
          'Máy chủ phát tán mã độc từ URLhaus của abuse.ch, qua danh sách của dự án malware-filter.',
      'src_hagezi_multi_name': 'HaGeZi Multi NORMAL',
      'src_hagezi_multi_desc':
          'Danh sách lớn, đa dụng: quảng cáo, theo dõi và các tên miền không mong muốn khác. Chặn được nhiều hơn; tốn thêm khoảng 6 MB bộ nhớ.',
      'src_stevenblack_porn_name': 'StevenBlack — Nội dung người lớn',
      'src_stevenblack_porn_desc':
          'Chỉ gồm trang người lớn. Bật thì bộ lọc Người lớn mới có tác dụng; tốn thêm khoảng 4 MB bộ nhớ.',
      'samples_none': 'Chưa có mẫu nào',
      'samples_last': '%s mẫu gần nhất',
    },
    'ko': {
      // ---------------------------------------------------------- dashboard
      'app_title': 'AEGIS NET',
      'app_subtitle': 'Rust 기반 개인정보 보안 방화벽',
      'protected': '보호됨',
      'unprotected': '보호 안 됨',
      'paused': '일시 정지됨',
      'tap_to_start': '탭하여 시작',
      'connecting': '연결 중',
      'total_queries': '총 쿼리 수',
      'ads_blocked': '차단된 광고',
      'block_rate': '차단율',
      'data_saved': '절약된 데이터',
      'traffic_overview': '트래픽 및 지연 시간',
      'pause': '일시 정지',
      'resume_now': '지금 다시 시작',
      'rules_title': '필터 규칙 및 엔진',
      'logs_title': '실시간 쿼리 로그',
      'analytics_title': '상세 분석 및 보고서',
      'settings_title': '설정 및 확장 기능',
      'theme_title': '사이버펑크 네온 테마',
      'language_title': '앱 언어 설정',
      'export_json': 'JSON 내보내기',
      'speed_test': '속도 테스트',
      'export_logs': '로그 내보내기 (CSV)',
      'vpn_diagnostics': 'VPN 진단',
      'vpn_err_consent_denied': 'VPN 권한이 거부되었습니다. 전원 버튼을 다시 누르고 확인을 선택하세요.',
      'vpn_err_consent_unavailable':
          '이 ROM에서 VPN 권한 대화상자가 표시되지 않았습니다. Xiaomi/MIUI: 설정 > 앱 > AegisNet에서 "자동 시작"과 "백그라운드 팝업 표시"를 켠 뒤 다시 시도하세요.',
      'vpn_err_not_established':
          '시스템이 VPN 생성을 거부했습니다. Xiaomi/MIUI: 설정 > 연결 및 공유 > VPN에서 다른 VPN 프로필을 삭제하고, AegisNet의 배터리 절약을 "제한 없음"으로 설정한 뒤 다시 시도하세요.',
      'vpn_err_timeout': '터널 시작 대기 시간이 초과되었습니다. 앱을 다시 열고 시도하세요.',
      'vpn_err_generic': 'VPN을 시작할 수 없습니다',
      'private_dns_title': '비공개 DNS가 AegisNet을 우회하고 있습니다',
      'private_dns_body':
          '이 기기는 고정 비공개 DNS 제공업체로 설정되어 있어 Android가 모든 조회를 그쪽으로 직접 보내므로 AegisNet은 아무것도 볼 수 없습니다. 현재 필터링되는 것이 없습니다. 차단을 되돌리려면 비공개 DNS를 "자동" 또는 "사용 안 함"으로 설정하세요.',
      'private_dns_action': '비공개 DNS 설정 열기',
      'desktop_proxy_title': '아직 아무것도 필터링되지 않습니다',
      'desktop_proxy_ready':
          '데스크톱은 스스로 DNS를 가로챌 수 없습니다. AegisNet이 127.0.0.1에서 쿼리에 응답하고 있으니, 이를 시스템 DNS 서버로 지정하면 필터링이 시작됩니다.',
      'desktop_proxy_high_port':
          '데스크톱은 스스로 DNS를 가로챌 수 없고 53 포트를 사용할 수 없어 AegisNet은 127.0.0.1:%s 에 있습니다. 시스템 DNS 설정은 포트 없는 주소만 받으므로 리졸버로 쓸 수 없습니다 — 다음으로 테스트하세요: dig -p %s @127.0.0.1 example.com',

      // ------------------------------------------------------------- common
      'common_cancel': '취소',
      'common_close': '닫기',
      'common_add': '추가',
      'common_restore': '복원',

      // ----------------------------------------------------------- app lock
      'lock_title': '앱 잠금 (PIN)',
      'lock_desc':
          'AegisNet을 열 때나 30초 넘게 나갔다가 돌아올 때, 그리고 보호를 약하게 하는 작업(끄기·일시 중지, 도메인 허용, 필터 끄기, 앱의 VPN 우회, 백업 복원) 전에 PIN을 묻습니다.',
      'lock_enter_pin': 'PIN을 입력하세요',
      'lock_new_pin': '4~6자리 PIN을 정하세요',
      'lock_confirm_pin': '같은 PIN을 한 번 더 입력하세요',
      'lock_mismatch': '두 PIN이 다릅니다. 다시 정하세요.',
      'lock_wrong': 'PIN이 틀렸습니다',
      'lock_wait': '틀린 시도가 너무 많습니다. %s초 후에 다시 시도하세요.',
      'lock_change': 'PIN 변경',
      'lock_enabled_msg': '앱 잠금이 켜졌습니다.',
      'lock_key_delete': '숫자 지우기',
      'lock_key_ok': 'PIN 확인',
      'lock_disabled_msg': '앱 잠금이 꺼졌습니다.',
      'lock_changed_msg': 'PIN이 변경되었습니다.',
      'lock_locked_title': 'AegisNet이 잠겨 있습니다',
      'lock_forgot':
          'PIN을 잊었나요? Android 설정에서 앱 데이터를 지우면 PIN이 사라지며, 규칙과 목록도 함께 지워집니다.',

      // --------------------------------------------------------- navigation
      'nav_dashboard': '대시보드',
      'nav_rules': '규칙',
      'nav_logs': '로그',
      'nav_analytics': '분석',
      'nav_settings': '설정',

      // ---------------------------------------------------------- analytics
      'analytics_top_blocked': '가장 많이 차단된 광고 네트워크',
      'analytics_no_blocked': '아직 차단된 쿼리가 없습니다',
      'analytics_top_requested': '요청이 많은 도메인',
      'analytics_no_resolved': '아직 처리된 쿼리가 없습니다',
      'app_unknown': '알 수 없는 앱',
      'app_system': 'Android 시스템',
      'app_uid': 'UID %s',
      'app_block': '이 앱의 모든 조회 거부',
      'app_unblock': '이 앱의 조회 다시 허용',
      'app_blocked_badge': '차단됨',
      'app_blocked_notice':
          '%s 앱은 더 이상 주소를 조회할 수 없습니다. 최근에 조회한 주소는 몇 분 동안 계속 동작할 수 있습니다.',
      'app_unblocked_notice': '%s 앱이 다시 주소를 조회할 수 있습니다.',
      'analytics_top_apps': '쿼리가 많은 앱',
      'analytics_no_apps': '아직 쿼리한 앱이 없습니다',
      'analytics_apps_need_android10': '앱을 구분하려면 Android 10 이상이 필요합니다',
      'app_query_counts': '쿼리 %total개 · 차단 %blocked개',
      'logs_filter_app': '앱별 필터',
      'logs_app_chip': '앱: %s',
      'analytics_recent_rate': '최근 쿼리 속도',
      'analytics_no_traffic': '아직 기록된 트래픽이 없습니다',

      // --------------------------------------------------------------- logs
      'logs_filter_hint': '도메인으로 검색...',
      'logs_chip_all': '전체',
      'logs_blocked': '차단됨',
      'logs_allowed': '허용됨',
      'logs_empty': '아직 수집된 쿼리가 없습니다',
      'logs_empty_app': '이 앱의 최근 쿼리가 없습니다 — 로그는 최근 50개만 보관합니다',
      'logs_action_allow': '이 도메인 항상 허용',
      'logs_action_allow_for': '잠시 허용',
      'logs_allow_15m': '15분',
      'logs_allow_1h': '1시간',
      'logs_allow_1d': '1일',
      'logs_allowed_until': '{time}까지 허용 중. 탭하면 바로 다시 차단',
      'logs_timed_allow_added': '{domain}을(를) {time}까지 허용합니다.',
      'logs_timed_allow_stopped': '{domain}을(를) 다시 차단합니다.',
      'logs_action_unallow': '허용 목록에서 제거',
      'logs_action_block': '이 도메인 항상 차단',
      'logs_action_unblock': '차단 목록에서 제거',
      'logs_action_copy': '도메인 복사',
      'logs_allow_added': '{domain}을(를) 항상 허용합니다.',
      'logs_block_added': '{domain}을(를) 항상 차단합니다.',
      'logs_rule_removed': '{domain}에 대한 규칙을 제거했습니다.',
      'logs_copied': '{domain}을(를) 복사했습니다.',
      'reason_ads': '광고 필터로 차단됨',
      'reason_trackers': '추적기 필터로 차단됨',
      'reason_malware': '악성코드 필터로 차단됨',
      'reason_adult': '성인 필터로 차단됨',
      'reason_custom_rule': '내 차단 목록으로 차단됨',
      'reason_app': '이 앱은 모든 조회가 차단되어 있습니다',
      'reason_bypass': '앱이 필터를 우회하지 못하도록 차단됨 (공용 보안 DNS 서버)',
      'reason_safesearch': '제한된 버전으로 연결됨 (세이프서치 또는 YouTube 제한 모드)',
      'reason_custom_host': '내 사용자 지정 호스트 매핑으로 응답함',
      'reason_allowlist': '내 허용 목록으로 허용됨',
      'reason_temporary_allow': '잠시 허용됨',
      'reason_exception': '필터 목록의 예외 규칙으로 허용됨',
      'reason_builtin': '기본 제공 목록',
      'reason_blocked': '필터로 차단됨',
      'reason_none': '어떤 차단 목록에도 없음',
      'reason_alias': '차단됨: %s의 별칭',
      'reason_idn': '차단됨: 국제화 도메인 이름 (다른 사이트를 흉내 낼 수 있음)',
      'settings_network_title': '보호할 네트워크',
      'settings_network_desc':
          '필터링을 적용할 네트워크를 고릅니다. 제외된 네트워크에서는 터널이 켜진 채로 DNS를 필터링 없이 통과시키고, 포함된 네트워크로 바뀌면 자동으로 다시 필터링합니다. Wi-Fi와 모바일 데이터 구분에는 추가 권한이 필요 없습니다.',
      'network_scope_all': '모든 네트워크',
      'network_scope_wifi': 'Wi-Fi만',
      'network_scope_mobile': '모바일 데이터만',
      'settings_ssid_title': '이 Wi-Fi 네트워크는 제외',
      'settings_ssid_desc':
          '여기 적힌 Wi-Fi 네트워크에서는 보호가 적용되지 않습니다. 예를 들어 이미 필터링하는 집 네트워크가 있습니다. Android는 위치 권한이 있는 앱에만 Wi-Fi 이름을 보여 주므로, 이 기능을 켜면 그 권한을 요청합니다. AegisNet은 연결된 Wi-Fi의 이름을 읽는 데만 쓰며 위치는 절대 읽지 않습니다.',
      'ssid_hint': 'Wi-Fi 이름 (정확히, 대소문자 구분)',
      'ssid_add_current': '현재 Wi-Fi 추가',
      'ssid_current_unknown': '현재 Wi-Fi 네트워크의 이름을 읽을 수 없습니다.',
      'ssid_invalid': '올바른 Wi-Fi 이름이 아니거나 이미 목록에 있습니다.',
      'ssid_denied':
          '정확한 위치 권한이 없어 Wi-Fi 이름을 읽을 수 없습니다. 목록은 사용되지 않으며 위의 네트워크 선택은 그대로 적용됩니다.',
      'ssid_grant': '위치 허용',
      'ssid_background_note':
          '위치가 앱 사용 중에만 허용되어 있어, 네트워크 이름은 그 네트워크에서 AegisNet을 열 때 읽힙니다. 그전까지는 일반 Wi-Fi 네트워크로 취급됩니다. 앱이 닫혀 있어도 목록이 작동하게 하려면 "항상 허용"을 선택하세요.',
      'ssid_background_action': '항상 허용',
      'ssid_location_off':
          '이 기기에서 위치가 꺼져 있어 Wi-Fi 이름을 읽을 수 없습니다. 켜기 전까지 목록은 사용되지 않습니다.',
      'network_idle_title': '이 네트워크에서는 필터링하지 않음',
      'network_idle_body':
          '이 네트워크는 보호하지 않도록 선택했습니다 (설정 > 보호할 네트워크). 포함된 네트워크로 바뀌면 AegisNet이 자동으로 다시 필터링합니다.',
      'settings_idn_title': '모양이 비슷한 국제화 도메인 차단',
      'settings_idn_desc':
          '피싱 사이트는 다른 문자 체계의 글자로 실제 주소를 흉내 낼 수 있습니다. 예를 들어 라틴 문자 "a" 대신 키릴 문자 "а"를 씁니다. 이 기능을 켜면 AegisNet은 악센트 문자를 포함해 기본 a-z 이외의 글자가 들어간 모든 도메인 이름(기술적 형태로는 "xn--"로 시작하는 부분이 있는 이름)을 차단합니다. 허용 목록에 있는 도메인은 계속 작동합니다. 한글 도메인처럼 이런 글자를 쓰는 주소의 사이트를 방문한다면 꺼 두세요.',
      'settings_youtube_title': 'YouTube 제한 모드',
      'settings_youtube_desc':
          '이 기기를 쓰는 모든 사람에게 브라우저와 YouTube 앱에서 부적절할 수 있는 동영상과 댓글을 숨깁니다. 엄격은 보통보다 더 많이 숨깁니다. 여기서 켜져 있는 동안에는 로그인한 계정에서 끌 수 없습니다. 보려던 동영상이 일부 숨겨질 수 있습니다. 앱이 이전 응답을 기억하는 동안에는 변경 사항이 적용되기까지 몇 분 걸릴 수 있습니다.',
      'settings_youtube_off': '끄기',
      'settings_youtube_moderate': '보통',
      'settings_youtube_strict': '엄격',
      'settings_cname_title': '사이트 자체 주소 뒤에 숨은 추적기 차단',
      'settings_cname_desc':
          '일부 사이트는 자체 도메인 이름 아래에서 추적 회사를 가리키는 추적기를 운영합니다. AegisNet은 이것도 차단합니다. 허용한 도메인은 이 방식으로 절대 차단되지 않습니다. 사이트가 작동하지 않으면 끄세요.',
      'automation_title': '자동화 앱 허용',
      'automation_desc':
          '이 설정이 켜져 있으면 Tasker, MacroDroid, Automate 같은 앱이 보호를 켜거나 끄고, 일시 중지하고, 상태를 읽을 수 있습니다. 아래 목록의 앱이 보낸 명령만 받습니다. Android는 Android 14부터, 보내는 앱이 공유할 때만 그 앱을 알려 줍니다. 이름만 스스로 밝힌 앱은 보호를 켜는 것만 할 수 있습니다. 앱 잠금이 켜져 있으면 보호를 켜는 것만 가능합니다.',
      'automation_reference': '인텐트 참조',
      'automation_copy': '복사',
      'automation_copied': '인텐트 참조를 복사했습니다',
      'automation_apps_title': '허용된 앱',
      'automation_apps_empty': '아직 앱이 없습니다: 모든 앱의 명령을 무시합니다.',
      'automation_app_hint': '패키지 이름, 예: net.dinglisch.android.taskerm',
      'automation_app_pick': '설치된 앱 선택',
      'automation_app_invalid': '패키지 이름이 아닙니다',
      'test_domain_title': '도메인 테스트',
      'test_domain_hint': '예: ads.example.com',
      'test_domain_run': '테스트',
      'history_title': '최근 30일',
      'history_empty':
          '아직 기록이 없습니다. 하루별 쿼리 수와 차단 수가 앱이나 휴대폰을 다시 시작해도 30일 동안 여기에 보관됩니다.',
      'history_allowed': '허용',
      'history_blocked': '차단',
      'history_top': '가장 많이 차단됨: %s',
      'history_today': '오늘',
      'history_counts': '쿼리 %total개 · 차단 %blocked개',
      'test_domain_blocked': '차단됩니다',
      'test_domain_allowed': '차단되지 않습니다',
      'test_domain_invalid': 'example.com 같은 도메인 이름을 입력하세요',
      'test_domain_note': '이 기기의 규칙으로 확인합니다. 네트워크로 아무것도 보내지 않습니다.',
      'logs_csv_copied': '로그 {count}건을 CSV로 클립보드에 복사했습니다.',

      // -------------------------------------------------------------- rules
      'rules_synced_count': '차단 규칙 %s개를 동기화했습니다!',
      'rules_synced': '필터 목록을 엔진과 동기화했습니다.',
      'rules_add_url_title': '사용자 차단 목록 URL 추가',
      'rules_list_name_hint': '목록 이름 (예: OISD Basic)',
      'rules_enter_name_url': '이름과 http(s) URL을 입력하세요',
      'rules_custom_desc': '사용자 지정 필터 목록',
      'rules_already_subscribed': '이미 구독 중인 목록입니다',
      'rules_add_list': '목록 추가',
      'rules_sync_tooltip': '실시간 규칙 동기화',
      'rules_tab_presets': '필터 프리셋',
      'rules_tab_custom': '사용자 규칙',
      'rules_tab_hosts': '로컬 DNS 호스트',
      'rules_subscribe': '필터 목록 구독',
      'rules_add_url': 'URL 추가',
      'rules_import_file': '파일 가져오기',
      'rules_import_desc': '파일에서 가져옴: 도메인 %s개',
      'rules_import_default_name': '가져온 목록',
      'rules_import_added': '도메인 %1개 추가됨 (%2줄 건너뜀 또는 중복)',
      'rules_import_empty':
          '도메인을 찾지 못했습니다. hosts 파일이나 한 줄에 도메인 하나씩 적힌 목록을 선택하세요.',
      'rules_import_duplicate': '이미 가져온 목록입니다',
      'rules_import_failed': '이 파일을 가져올 수 없습니다',
      'rules_import_too_large': '차단 목록으로 보기에는 파일이 너무 큽니다 (32MB 초과)',
      'rules_import_remove': '가져온 목록 삭제',
      'rules_add_domain': '도메인 규칙 추가',
      'rules_domain_hint': '예: example.com',
      'rules_allow': '허용',
      'rules_block': '차단',
      'rules_whitelist_title': '사용자 허용 목록 (항상 허용)',
      'rules_no_whitelist': '허용 목록이 비어 있습니다',
      'rules_hosts_desc': '원격 서버 조회 없이 로컬에서 DNS 결과를 지정합니다.',
      'rules_host_domain_hint': '도메인 (예: myrouter.local)',
      'rules_host_ip_hint': 'IP (192.168.1.1)',
      'rules_enter_domain_map': '매핑할 도메인을 입력하세요',
      'rules_map': '매핑',
      'rules_active_mappings': '활성 매핑 목록',
      'rules_no_mappings': '정의된 매핑이 없습니다',

      // ----------------------------------------------------------- settings
      'settings_measuring': 'DNS 지연 시간 측정 중...',
      'settings_fastest': '가장 빠름',
      'settings_upstream': '업스트림 DNS 서버',
      'dns_cloudflare_desc': '가장 빠르고 프라이버시 중심',
      'dns_google_desc': '전 세계적으로 안정적',
      'dns_adguard_desc': '광고 차단 기능이 있는 DNS',
      'dns_quad9_desc': '악성코드 및 위협 차단',
      'settings_doh_hint':
          '사용자 지정 서버: https://dns.nextdns.io/xxxxxx 또는 tls://1.1.1.1',
      'settings_upstream_saved': '사용자 지정 DNS 서버를 저장했습니다.',
      'settings_upstream_invalid':
          '사용할 수 없는 서버입니다. https:// DoH URL, 또는 tls:// 나 quic:// 뒤에 host[:port][#name] 형식으로 입력하세요.',
      'settings_split_title': '앱별 분할 터널링 (VPN 우회)',
      'settings_split_desc': '선택한 앱은 Aegis VPN을 우회해 직접 연결됩니다.',
      'settings_pkg_hint': '패키지 이름 (예: com.example.app)',
      'settings_new_apps_title': '새 앱',
      'settings_new_apps_desc': '보호가 켜져 있을 때 설치된 앱을 어떻게 할지 정합니다. Android는 '
          '런처 아이콘이 있는 앱만 AegisNet에 알려 줍니다.',
      'settings_new_apps_filter': '필터링 (이전과 같이)',
      'settings_new_apps_exclude': 'VPN에서 제외',
      'settings_new_apps_block': 'DNS 조회 차단',
      'settings_new_apps_notify': '새 앱마다 알림 받기',
      'settings_new_apps_notify_desc': '제외하거나 차단한 앱은 항상 알림이 오며, 알림의 버튼으로 선택을 '
          '바꿀 수 있습니다.',
      'new_app_notice_title': '새 앱: %s',
      'new_app_notice_filter': '조회가 필터를 거칩니다.',
      'new_app_notice_exclude': 'VPN에서 제외되어 필터링되지 않습니다.',
      'new_app_notice_block': '조회가 차단됩니다.',
      'new_app_notice_action_filter': '필터링',
      'new_app_notice_action_exclude': '제외',
      'new_app_notice_action_block': '차단',
      'new_app_notice_channel': '새 앱',
      'settings_intercept_title': '앱의 필터 우회 차단',
      'settings_intercept_desc':
          'Google, Cloudflare, Quad9 등 공개 리졸버로 직접 보내는 DNS를 가로채고 암호화 DNS를 차단해 앱이 필터링된 DNS를 쓰게 합니다. 앱이 8.8.8.8 핑으로 연결을 확인하거나 자체 DNS-over-HTTPS가 필요하면 끄세요.',
      'settings_intercept_desc_names_only':
          'Google, Cloudflare, Quad9 등의 암호화 DNS 서버를 이름으로 차단해 앱이 필터링된 DNS를 쓰게 합니다.',
      'settings_applying': '적용 중…',
      'settings_schedule_title': '예약된 자녀 보호',
      'settings_schedule_desc': '%1부터 %2까지 성인 콘텐츠 필터를 적용한 뒤 원래 설정으로 되돌립니다.',
      'settings_licences': '오픈소스 라이선스',
      'settings_backup_title': '설정 백업 및 복원',
      'settings_backup_json': 'JSON 백업',
      'settings_exported_title': '내보낸 설정 JSON',
      'settings_restore_json': 'JSON 복원',
      'settings_paste_title': '설정 JSON 붙여넣기',
      'settings_paste_hint': '여기에 JSON을 붙여넣으세요...',
      'settings_restored_ok': '설정을 복원했습니다!',
      'settings_invalid_json': '잘못된 JSON 설정 형식입니다',
      'settings_ios_profile': 'iOS 암호화 DNS 프로파일 설치',
      'settings_profile_ok': '프로파일을 생성했습니다! iOS 설정 > 다운로드된 프로파일에서 확인 후 설치하세요.',
      'settings_profile_failed': '프로파일 생성에 실패했습니다.',
      'count_blocked': '%s회 차단',
      'count_queries': '%s회 요청',
      'benchmark_results': '⚡ DNS 속도 측정 결과',

      // ------------------------------------------------ filter list metadata
      'src_adguard_dns_name': 'AdGuard DNS 필터',
      'src_adguard_dns_desc': '모바일 앱과 트래커를 겨냥한 AdGuard 공식 DNS 필터입니다.',
      'src_stevenblack_name': 'StevenBlack 통합 호스트',
      'src_stevenblack_desc': '광고 서버와 악성코드를 차단하는 통합 hosts 파일입니다.',
      'src_pgl_yoyo_name': 'Peter Lowe 광고·추적 서버 목록',
      'src_pgl_yoyo_desc': '수작업으로 선별한 목록. 작고 오탐이 적습니다.',
      'src_oisd_small_name': 'OISD Small',
      'src_oisd_small_desc': '사이트를 망가뜨리지 않도록 선별한 광고·추적 도메인 모음입니다.',
      'src_urlhaus_name': 'URLhaus 악성코드 호스트',
      'src_urlhaus_desc':
          '악성코드를 배포 중인 abuse.ch URLhaus 호스트로, malware-filter 프로젝트의 목록을 사용합니다.',
      'src_hagezi_multi_name': 'HaGeZi Multi NORMAL',
      'src_hagezi_multi_desc':
          '광고·추적 및 기타 원치 않는 도메인을 폭넓게 막는 대형 목록입니다. 더 많이 차단하지만 메모리를 약 6 MB 더 사용합니다.',
      'src_stevenblack_porn_name': 'StevenBlack 성인 사이트 호스트',
      'src_stevenblack_porn_desc':
          '성인 사이트 전용. 켜야 성인 필터가 동작하며 약 4 MB의 메모리를 더 사용합니다.',
      'samples_none': '아직 샘플이 없습니다',
      'samples_last': '최근 %s개 샘플',
    },
    'ja': {
      // ---------------------------------------------------------- dashboard
      'app_title': 'AEGIS NET',
      'app_subtitle': 'Rust駆動のプライバシーガード',
      'protected': '保護中',
      'unprotected': '未保護',
      'paused': '一時停止中',
      'tap_to_start': 'タップして開始',
      'connecting': '接続中',
      'total_queries': '総クエリ数',
      'ads_blocked': 'ブロックされた広告',
      'block_rate': 'ブロック率',
      'data_saved': '節約されたデータ',
      'traffic_overview': 'トラフィックとレイテンシ',
      'pause': '一時停止',
      'resume_now': '今すぐ再開',
      'rules_title': 'フィルタールールとエンジン',
      'logs_title': 'リアルタイムログ',
      'analytics_title': '詳細分析とレポート',
      'settings_title': '設定と拡張機能',
      'theme_title': 'サイバーパンクネオンカラー',
      'language_title': 'アプリ言語設定',
      'export_json': 'JSONエクスポート',
      'speed_test': 'スピードテスト',
      'export_logs': 'ログエクスポート (CSV)',
      'vpn_diagnostics': 'VPN診断',
      'vpn_err_consent_denied': 'VPNの権限が拒否されました。電源ボタンをもう一度押してOKを選択してください。',
      'vpn_err_consent_unavailable':
          'このROMではVPN許可ダイアログが表示されませんでした。Xiaomi/MIUI: 設定 > アプリ > AegisNet で「自動起動」と「バックグラウンドでのポップアップ表示」を有効にしてから再試行してください。',
      'vpn_err_not_established':
          'システムがVPNの作成を拒否しました。Xiaomi/MIUI: 設定 > 接続と共有 > VPN で他のVPNプロファイルを削除し、AegisNetのバッテリー節約を「制限なし」にしてから再試行してください。',
      'vpn_err_timeout': 'トンネル開始の待機がタイムアウトしました。アプリを開き直してください。',
      'vpn_err_generic': 'VPNを開始できませんでした',
      'private_dns_title': 'プライベートDNSがAegisNetを迂回しています',
      'private_dns_body':
          'この端末は固定のプライベートDNSプロバイダに設定されているため、Androidはすべての名前解決をそこへ直接送り、AegisNetは何も受け取りません。現在フィルタリングは行われていません。ブロックを復元するにはプライベートDNSを「自動」または「オフ」に設定してください。',
      'private_dns_action': 'プライベートDNS設定を開く',
      'desktop_proxy_title': 'まだ何もフィルタリングされていません',
      'desktop_proxy_ready':
          'デスクトップは自力でDNSを捕捉できません。AegisNetが127.0.0.1でクエリに応答しているので、これをシステムのDNSサーバーに設定するとフィルタリングが始まります。',
      'desktop_proxy_high_port':
          'デスクトップは自力でDNSを捕捉できず、ポート53も使えなかったため、AegisNetは127.0.0.1:%s にいます。システムのDNS設定はポートなしのアドレスしか受け付けないためリゾルバとしては使えません — 次で確認してください: dig -p %s @127.0.0.1 example.com',

      // ------------------------------------------------------------- common
      'common_cancel': 'キャンセル',
      'common_close': '閉じる',
      'common_add': '追加',
      'common_restore': '復元',

      // ----------------------------------------------------------- app lock
      'lock_title': 'アプリロック（PIN）',
      'lock_desc':
          'AegisNetを開いたとき、30秒以上離れてから戻ったとき、そして保護を弱める操作（オフ・一時停止、ドメインの許可、フィルターのオフ、アプリのVPN除外、バックアップの復元）の前にPINを求めます。',
      'lock_enter_pin': 'PINを入力',
      'lock_new_pin': '4〜6桁のPINを決めてください',
      'lock_confirm_pin': '同じPINをもう一度入力',
      'lock_mismatch': '2つのPINが一致しません。もう一度決めてください。',
      'lock_wrong': 'PINが違います',
      'lock_wait': '間違いが多すぎます。%s秒後にもう一度お試しください。',
      'lock_change': 'PINを変更',
      'lock_enabled_msg': 'アプリロックをオンにしました。',
      'lock_key_delete': '数字を削除',
      'lock_key_ok': 'PINを確定',
      'lock_disabled_msg': 'アプリロックをオフにしました。',
      'lock_changed_msg': 'PINを変更しました。',
      'lock_locked_title': 'AegisNetはロック中です',
      'lock_forgot': 'PINを忘れた場合は、Androidの設定でアプリのデータを消去すると解除されます（ルールとリストも消えます）。',

      // --------------------------------------------------------- navigation
      'nav_dashboard': 'ホーム',
      'nav_rules': 'ルール',
      'nav_logs': 'ログ',
      'nav_analytics': '分析',
      'nav_settings': '設定',

      // ---------------------------------------------------------- analytics
      'analytics_top_blocked': 'ブロック上位の広告ネットワーク',
      'analytics_no_blocked': 'ブロックされたクエリはまだありません',
      'analytics_top_requested': 'リクエストの多いドメイン',
      'analytics_no_resolved': '解決されたクエリはまだありません',
      'app_unknown': '不明なアプリ',
      'app_system': 'Android システム',
      'app_uid': 'UID %s',
      'app_block': 'このアプリの名前解決をすべて拒否',
      'app_unblock': 'このアプリの名前解決を再び許可',
      'app_blocked_badge': 'ブロック中',
      'app_blocked_notice': '%s はアドレスを解決できなくなりました。直前に解決したアドレスは数分間使える場合があります。',
      'app_unblocked_notice': '%s は再びアドレスを解決できます。',
      'analytics_top_apps': 'クエリの多いアプリ',
      'analytics_no_apps': 'まだクエリしたアプリはありません',
      'analytics_apps_need_android10': 'アプリを区別するには Android 10 以降が必要です',
      'app_query_counts': 'クエリ %total 件 · ブロック %blocked 件',
      'logs_filter_app': 'アプリで絞り込む',
      'logs_app_chip': 'アプリ: %s',
      'analytics_recent_rate': '直近のクエリ数',
      'analytics_no_traffic': 'トラフィックはまだ記録されていません',

      // --------------------------------------------------------------- logs
      'logs_filter_hint': 'ドメインで絞り込み...',
      'logs_chip_all': 'すべて',
      'logs_blocked': 'ブロック',
      'logs_allowed': '許可',
      'logs_empty': 'クエリはまだ記録されていません',
      'logs_empty_app': 'このアプリの最近のクエリはありません — ログは直近 50 件のみ保持します',
      'logs_action_allow': 'このドメインを常に許可',
      'logs_action_allow_for': 'しばらく許可',
      'logs_allow_15m': '15分',
      'logs_allow_1h': '1時間',
      'logs_allow_1d': '1日',
      'logs_allowed_until': '{time} まで許可中。タップですぐに再ブロック',
      'logs_timed_allow_added': '{domain} を {time} まで許可します。',
      'logs_timed_allow_stopped': '{domain} を再びブロックします。',
      'logs_action_unallow': '許可リストから削除',
      'logs_action_block': 'このドメインを常にブロック',
      'logs_action_unblock': 'ブロックリストから削除',
      'logs_action_copy': 'ドメインをコピー',
      'logs_allow_added': '{domain} を常に許可します。',
      'logs_block_added': '{domain} を常にブロックします。',
      'logs_rule_removed': '{domain} のルールを削除しました。',
      'logs_copied': '{domain} をコピーしました。',
      'reason_ads': '広告フィルターでブロック',
      'reason_trackers': 'トラッカーフィルターでブロック',
      'reason_malware': 'マルウェアフィルターでブロック',
      'reason_adult': 'アダルトフィルターでブロック',
      'reason_custom_rule': 'あなたのブロックリストでブロック',
      'reason_app': 'このアプリはすべての名前解決がブロックされています',
      'reason_bypass': 'アプリがフィルターを回避しないようブロック(公開のセキュアDNSサーバー)',
      'reason_safesearch': '制限付きの版へ転送(セーフサーチまたは YouTube 制限付きモード)',
      'reason_custom_host': 'あなたのカスタムホスト設定で応答',
      'reason_allowlist': 'あなたの許可リストで許可',
      'reason_temporary_allow': '一時的に許可',
      'reason_exception': 'フィルターリストの例外ルールで許可',
      'reason_builtin': '組み込みリスト',
      'reason_blocked': 'フィルターでブロック',
      'reason_none': 'どのブロックリストにも含まれていません',
      'reason_alias': 'ブロック: %s のエイリアス',
      'reason_idn': 'ブロック: 国際化ドメイン名(別のサイトを装っている可能性)',
      'settings_network_title': '保護するネットワーク',
      'settings_network_desc':
          'フィルタリングを行うネットワークを選びます。対象外のネットワークではトンネルはオンのまま DNS をフィルタリングせずに通し、対象のネットワークに移ると自動でフィルタリングを再開します。Wi-Fi とモバイルデータの区別に追加の権限は不要です。',
      'network_scope_all': 'すべてのネットワーク',
      'network_scope_wifi': 'Wi-Fi のみ',
      'network_scope_mobile': 'モバイルデータのみ',
      'settings_ssid_title': 'これらの Wi-Fi ネットワークを除外',
      'settings_ssid_desc':
          'ここに登録した Wi-Fi ネットワークでは保護を行いません(例: すでにフィルタリングしている自宅のネットワーク)。Android は位置情報の権限を持つアプリにしか Wi-Fi 名を見せないため、オンにするとその権限を求めます。AegisNet は接続中の Wi-Fi の名前を読むためだけに使い、位置情報は読みません。',
      'ssid_hint': 'Wi-Fi 名(正確に、大文字と小文字を区別)',
      'ssid_add_current': '現在の WI-FI を追加',
      'ssid_current_unknown': '現在の Wi-Fi ネットワークの名前を読み取れませんでした。',
      'ssid_invalid': '有効な Wi-Fi 名ではないか、すでに登録されています。',
      'ssid_denied':
          '正確な位置情報の権限がないため Wi-Fi 名を読み取れません。リストは使われず、上のネットワークの選択はそのまま適用されます。',
      'ssid_grant': '位置情報を許可',
      'ssid_background_note':
          '位置情報はアプリの使用中のみ許可されているため、ネットワーク名はそのネットワークで AegisNet を開いたときに読み取られます。それまでは通常の Wi-Fi として扱われます。アプリを閉じていてもリストを使うには「常に許可」を選んでください。',
      'ssid_background_action': '常に許可',
      'ssid_location_off': 'この端末で位置情報がオフのため Wi-Fi 名を読み取れません。オンにするまでリストは使われません。',
      'network_idle_title': 'このネットワークではフィルタリングしていません',
      'network_idle_body':
          'このネットワークは保護しないよう選択されています(設定 > 保護するネットワーク)。対象のネットワークに移ると AegisNet が自動でフィルタリングを再開します。',
      'settings_idn_title': '見た目が紛らわしい国際化ドメインをブロック',
      'settings_idn_desc':
          'フィッシングサイトは別の文字体系の文字で本物のアドレスを装うことがあります。たとえばラテン文字の「a」の代わりにキリル文字の「а」を使います。オンにすると、AegisNetはアクセント付き文字を含め、基本のa-z以外の文字を含むすべてのドメイン名(技術的な形式では「xn--」で始まる部分を含む名前)をブロックします。許可リストにあるドメインは引き続き使えます。日本語ドメインなど、こうした文字を使うアドレスのサイトを見る場合はオフのままにしてください。',
      'settings_youtube_title': 'YouTube 制限付きモード',
      'settings_youtube_desc':
          'このデバイスを使うすべての人に対し、ブラウザとYouTubeアプリで不適切な可能性のある動画とコメントを非表示にします。「厳しい」は「中」より多くを非表示にします。ここでオンの間は、ログインしたアカウントからオフにできません。見たい動画が一部表示されなくなることがあります。アプリが以前の応答を覚えている間は、変更の反映に数分かかることがあります。',
      'settings_youtube_off': 'オフ',
      'settings_youtube_moderate': '中',
      'settings_youtube_strict': '厳しい',
      'settings_cname_title': 'サイト自身のアドレスに隠れたトラッカーをブロック',
      'settings_cname_desc':
          '一部のサイトは自社ドメイン名の下でトラッキング企業を指すトラッカーを運用しています。AegisNetはそれもブロックします。許可したドメインがこの方法でブロックされることはありません。サイトが動かなくなったらオフにしてください。',
      'automation_title': '自動化アプリを許可',
      'automation_desc':
          'この設定がオンの間、Tasker、MacroDroid、Automate などのアプリが保護のオン・オフ、一時停止、状態の取得を行えます。下のリストにあるアプリからのコマンドだけを受け付けます。送信元のアプリを Android が教えるのは Android 14 以降で、そのアプリが共有した場合だけです。名前を名乗るだけのアプリは保護をオンにすることしかできません。アプリロックがオンのときは、保護をオンにすることしかできません。',
      'automation_reference': 'インテントの一覧',
      'automation_copy': 'コピー',
      'automation_copied': 'インテントの一覧をコピーしました',
      'automation_apps_title': '許可したアプリ',
      'automation_apps_empty': 'まだアプリがありません: どのアプリのコマンドも無視します。',
      'automation_app_hint': 'パッケージ名 (例: net.dinglisch.android.taskerm)',
      'automation_app_pick': 'インストール済みのアプリを選ぶ',
      'automation_app_invalid': 'パッケージ名ではありません',
      'test_domain_title': 'ドメインをテスト',
      'test_domain_hint': '例: ads.example.com',
      'test_domain_run': 'テスト',
      'history_title': '過去30日間',
      'history_empty':
          'まだ記録がありません。1日ごとのクエリ数とブロック数は、アプリやスマートフォンを再起動しても30日間ここに保存されます。',
      'history_allowed': '許可',
      'history_blocked': 'ブロック',
      'history_top': '最もブロックされたドメイン: %s',
      'history_today': '今日',
      'history_counts': 'クエリ %total 件 · ブロック %blocked 件',
      'test_domain_blocked': 'ブロックされます',
      'test_domain_allowed': 'ブロックされません',
      'test_domain_invalid': 'example.com のようなドメイン名を入力してください',
      'test_domain_note': 'この端末のルールで確認します。ネットワークには何も送信しません。',
      'logs_csv_copied': 'ログ {count} 件を CSV としてクリップボードにコピーしました。',

      // -------------------------------------------------------------- rules
      'rules_synced_count': '%s件のブロックルールを同期しました！',
      'rules_synced': 'フィルターリストをエンジンと同期しました。',
      'rules_add_url_title': 'カスタムブロックリストURLを追加',
      'rules_list_name_hint': 'リスト名（例: OISD Basic）',
      'rules_enter_name_url': '名前とhttp(s) URLを入力してください',
      'rules_custom_desc': 'ユーザー定義フィルターリスト',
      'rules_already_subscribed': 'そのリストは既に登録されています',
      'rules_add_list': 'リストを追加',
      'rules_sync_tooltip': 'ルールを同期',
      'rules_tab_presets': 'プリセット',
      'rules_tab_custom': 'カスタムルール',
      'rules_tab_hosts': 'ローカルDNSホスト',
      'rules_subscribe': 'フィルターリストを購読',
      'rules_add_url': 'URLを追加',
      'rules_import_file': 'ファイルを読み込む',
      'rules_import_desc': 'ファイルから読み込み: ドメイン%s件',
      'rules_import_default_name': '読み込んだリスト',
      'rules_import_added': '%1件のドメインを追加しました（%2行はスキップまたは重複）',
      'rules_import_empty': 'ドメインが見つかりません。hostsファイルか、1行に1ドメインのリストを選んでください。',
      'rules_import_duplicate': 'このリストは読み込み済みです',
      'rules_import_failed': 'このファイルを読み込めませんでした',
      'rules_import_too_large': 'ブロックリストとしては大きすぎるファイルです（32MB超）',
      'rules_import_remove': '読み込んだリストを削除',
      'rules_add_domain': 'ドメインルールを追加',
      'rules_domain_hint': '例: example.com',
      'rules_allow': '許可',
      'rules_block': 'ブロック',
      'rules_whitelist_title': 'ホワイトリスト（常に許可）',
      'rules_no_whitelist': '許可リストは空です',
      'rules_hosts_desc': 'リモートサーバーに問い合わせず、ローカルでDNSを上書きします。',
      'rules_host_domain_hint': 'ドメイン（例: myrouter.local）',
      'rules_host_ip_hint': 'IP (192.168.1.1)',
      'rules_enter_domain_map': 'マッピングするドメインを入力してください',
      'rules_map': 'マッピング',
      'rules_active_mappings': '有効なマッピング',
      'rules_no_mappings': 'マッピングは未設定です',

      // ----------------------------------------------------------- settings
      'settings_measuring': 'DNSの遅延を測定中...',
      'settings_fastest': '最速',
      'settings_upstream': '上流DNSリゾルバ',
      'dns_cloudflare_desc': '最速でプライバシー重視',
      'dns_google_desc': '世界的に安定した信頼性',
      'dns_adguard_desc': '広告ブロック機能付きDNS',
      'dns_quad9_desc': 'マルウェアと脅威をブロック',
      'settings_doh_hint':
          'カスタムサーバー: https://dns.nextdns.io/xxxxxx または tls://1.1.1.1',
      'settings_upstream_saved': 'カスタムDNSサーバーを保存しました。',
      'settings_upstream_invalid':
          '使用できないサーバーです。https:// のDoH URL、または tls:// か quic:// に続けて host[:port][#name] の形式で入力してください。',
      'settings_split_title': 'アプリ別スプリットトンネル（VPN除外）',
      'settings_split_desc': '選択したアプリはAegisのVPNを経由せず直接接続します。',
      'settings_pkg_hint': 'パッケージ名（例: com.example.app）',
      'settings_new_apps_title': '新しいアプリ',
      'settings_new_apps_desc': '保護がオンのときにインストールされたアプリの扱いです。Android が '
          'AegisNet に知らせるのはランチャーアイコンのあるアプリだけです。',
      'settings_new_apps_filter': 'フィルター（従来どおり）',
      'settings_new_apps_exclude': 'VPN から除外',
      'settings_new_apps_block': '名前解決をブロック',
      'settings_new_apps_notify': '新しいアプリごとに通知',
      'settings_new_apps_notify_desc': '除外またはブロックしたアプリは必ず通知され、通知のボタンで選択を'
          '変えられます。',
      'new_app_notice_title': '新しいアプリ: %s',
      'new_app_notice_filter': '名前解決はフィルターを通ります。',
      'new_app_notice_exclude': 'VPN から除外され、フィルターされません。',
      'new_app_notice_block': '名前解決はブロックされます。',
      'new_app_notice_action_filter': 'フィルター',
      'new_app_notice_action_exclude': '除外',
      'new_app_notice_action_block': 'ブロック',
      'new_app_notice_channel': '新しいアプリ',
      'settings_intercept_title': 'アプリによるフィルター回避を防ぐ',
      'settings_intercept_desc':
          'Google、Cloudflare、Quad9 などの公開リゾルバーへ直接送られる DNS を捕捉し、暗号化 DNS をブロックしてアプリをフィルター済み DNS に戻します。アプリが 8.8.8.8 への ping で接続を確認する場合や独自の DNS-over-HTTPS が必要な場合はオフにしてください。',
      'settings_intercept_desc_names_only':
          'Google、Cloudflare、Quad9 などの暗号化 DNS サーバーを名前でブロックし、アプリをフィルター済み DNS に戻します。',
      'settings_applying': '適用中…',
      'settings_schedule_title': 'ペアレンタルコントロールのスケジュール',
      'settings_schedule_desc': '%1から%2まで成人向けコンテンツをフィルタし、その後元の設定に戻します。',
      'settings_licences': 'オープンソースライセンス',
      'settings_backup_title': '設定のバックアップと復元',
      'settings_backup_json': 'JSONバックアップ',
      'settings_exported_title': 'エクスポートした設定JSON',
      'settings_restore_json': 'JSON復元',
      'settings_paste_title': '設定JSONを貼り付け',
      'settings_paste_hint': 'ここにJSONを貼り付け...',
      'settings_restored_ok': '設定を復元しました！',
      'settings_invalid_json': 'JSON設定の形式が正しくありません',
      'settings_ios_profile': 'iOS暗号化DNSプロファイルをインストール',
      'settings_profile_ok':
          'プロファイルを生成しました。iOSの設定 > ダウンロード済みプロファイルから確認してインストールしてください。',
      'settings_profile_failed': 'プロファイルの生成に失敗しました。',
      'count_blocked': '%s件ブロック',
      'count_queries': '%s件のクエリ',
      'benchmark_results': '⚡ DNSベンチマーク結果',

      // ------------------------------------------------ filter list metadata
      'src_adguard_dns_name': 'AdGuard DNSフィルター',
      'src_adguard_dns_desc': 'モバイルアプリとトラッカー向けのAdGuard公式DNSフィルターです。',
      'src_stevenblack_name': 'StevenBlack 統合ホスト',
      'src_stevenblack_desc': '広告サーバーとマルウェアをブロックする統合hostsファイルです。',
      'src_pgl_yoyo_name': 'Peter Lowe の広告・追跡サーバー一覧',
      'src_pgl_yoyo_desc': '手作業で選別された一覧。小さく誤検出が少ないです。',
      'src_oisd_small_name': 'OISD Small',
      'src_oisd_small_desc': 'サイトを壊さないよう調整された広告・追跡ドメインの厳選リストです。',
      'src_urlhaus_name': 'URLhaus マルウェアホスト',
      'src_urlhaus_desc':
          'マルウェアを配布しているabuse.ch URLhausのホストです。malware-filterプロジェクトのリストを使います。',
      'src_hagezi_multi_name': 'HaGeZi Multi NORMAL',
      'src_hagezi_multi_desc':
          '広告・追跡などの不要なドメインを幅広く集めた大型リストです。より多くブロックしますが、メモリを約6 MB多く使います。',
      'src_stevenblack_porn_name': 'StevenBlack アダルトホスト',
      'src_stevenblack_porn_desc':
          'アダルトサイトのみ。有効にするとアダルトフィルターが機能し、約4 MBのメモリを追加で使います。',
      'samples_none': 'サンプルはまだありません',
      'samples_last': '直近%s件のサンプル',
    },
  };

  static String get(String key) {
    return _localizedValues[lang]?[key] ?? _localizedValues['en']![key] ?? key;
  }

  /// [get] for keys that are not expected to exist for every caller.
  ///
  /// A filter list the user added themselves has no translation and never will,
  /// so its name has to fall through to whatever they typed. [get] cannot say
  /// that — it returns the key itself when it finds nothing.
  static String? maybe(String key) =>
      _localizedValues[lang]?[key] ?? _localizedValues['en']![key];

  /// Every key the English table defines. The test that keeps the four
  /// languages in step reads this rather than re-parsing the source.
  static Iterable<String> get keys => _localizedValues['en']!.keys;

  /// Languages offered in settings.
  static Iterable<String> get languages => _localizedValues.keys;

  /// Look up [key] in [lang] only, with no fallback to English. Used by the
  /// parity test — [get] would hide a missing translation behind the fallback.
  static String? rawFor(String language, String key) =>
      _localizedValues[language]?[key];

  /// Native failure codes from MainActivity/AegisVpnService mapped to advice
  /// the user can act on. Unknown codes still surface, with the raw code
  /// appended so a bug report carries it.
  static String vpnError(String code) {
    const messageKeys = <String, String>{
      'consent_denied': 'vpn_err_consent_denied',
      'consent_dialog_unavailable': 'vpn_err_consent_unavailable',
      'vpn_prepare_failed': 'vpn_err_consent_unavailable',
      'tunnel_not_established': 'vpn_err_not_established',
      'tunnel_permission_denied': 'vpn_err_not_established',
      'tunnel_refused': 'vpn_err_not_established',
      'tunnel_start_timeout': 'vpn_err_timeout',
    };

    final key = messageKeys[code];
    return key != null ? get(key) : '${get('vpn_err_generic')} ($code)';
  }
}
