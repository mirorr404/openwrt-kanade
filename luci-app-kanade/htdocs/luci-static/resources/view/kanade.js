'use strict';
'require view';
'require form';
'require fs';
'require ui';

function ctl(args) {
	return fs.exec('/usr/libexec/kanade-ctl', args).then(function(res) {
		return (res.stdout || '') + (res.stderr || '');
	});
}

function notify(text) {
	ui.addNotification(null, E('p', text), 'info');
}

return view.extend({
	load: function() {
		return ctl(['status']).catch(function() { return ''; });
	},

	render: function(statusText) {
		var m, s, o;
		var st = {};
		(statusText || '').split('\n').forEach(function(line) {
			var i = line.indexOf('=');
			if (i > 0) st[line.substring(0, i)] = line.substring(i + 1);
		});

		m = new form.Map('kanade', _('Kanade'),
			_('实验插件：Kanade 客户端（Chromium 网络栈 HTTP/3 + 抗丢包修复），在路由器上开 SOCKS5 入口。' +
			  '没有 TUN、没有分流，设备需手动填 SOCKS5 代理。服务端需 Linux + 双 Envoy 前置。' +
			  '核心是官方 glibc 构建，随包带 glibc 兼容层在 musl 的 OpenWrt 上运行，未经真机验证。'));

		s = m.section(form.TypedSection, 'kanade', _('状态'));
		s.anonymous = true;

		o = s.option(form.DummyValue, '_status', _('运行状态'));
		o.rawhtml = true;
		o.cfgvalue = function() {
			var running = st.running === '1';
			var html = running
				? '<span style="color:green"><strong>运行中</strong></span> (PID ' + (st.pid || '?') + ')'
				: '<span style="color:red"><strong>未运行</strong></span>';
			html += '<br/>版本：' + (st.version || 'not installed');
			html += '<br/>SOCKS5：' + (st.socks || '0.0.0.0:1080');
			return html;
		};

		o = s.option(form.Button, '_restart', _('重启服务'));
		o.inputtitle = _('重启');
		o.onclick = function() {
			return ctl(['restart']).then(function() {
				notify(_('Kanade 已重启，稍等几秒刷新状态。'));
			});
		};

		o = s.option(form.Button, '_log', _('查看日志'));
		o.inputtitle = _('日志');
		o.onclick = function() {
			return ctl(['log']).then(function(out) {
				ui.showModal(_('Kanade 日志'), [
					E('pre', { 'style': 'max-height:60vh;overflow:auto;white-space:pre-wrap' },
						out || _('暂无日志'))
				]);
			});
		};

		s = m.section(form.NamedSection, 'main', 'kanade', _('设置'));
		s.addremove = false;

		o = s.option(form.Flag, 'enabled', _('启用'));
		o.rmempty = false;

		o = s.option(form.Value, 'link', _('kanade:// 链接（可选）'));
		o.password = true;
		o.description = _('服务端 kanade-server --link 生成的链接。填了链接就不用填下面的服务器/用户名/密码。');

		o = s.option(form.Value, 'server', _('服务器地址'));
		o.placeholder = 'proxy.example.org';
		o.description = _('证书里的域名；用 SNI 时可以填 IP 或中转地址。');

		o = s.option(form.Value, 'port', _('端口'));
		o.datatype = 'port';
		o.default = '443';

		o = s.option(form.Value, 'sni', _('SNI（可选）'));
		o.placeholder = 'proxy.example.org';
		o.description = _('CDN/中转/裸 IP 时填证书域名。');

		o = s.option(form.Value, 'username', _('用户名'));
		o = s.option(form.Value, 'password', _('密码'));
		o.password = true;

		o = s.option(form.ListValue, 'loss', _('抗丢包模式'));
		o.value('b2on', _('b2on（默认，BBRv2 容忍丢包）'));
		o.value('b2on+recovery', _('b2on+recovery（额外修复通道，实验性）'));
		o.default = 'b2on';

		o = s.option(form.Value, 'socks_listen', _('SOCKS5 监听地址'));
		o.default = '0.0.0.0';
		o.description = _('0.0.0.0 = 局域网设备可用；127.0.0.1 = 仅路由器本机。注意不要暴露到公网。');

		o = s.option(form.Value, 'socks_port', _('SOCKS5 端口'));
		o.datatype = 'port';
		o.default = '1080';

		o = s.option(form.Value, 'socks_username', _('SOCKS5 用户名（可选）'));
		o = s.option(form.Value, 'socks_password', _('SOCKS5 密码（可选）'));
		o.password = true;

		return m.render();
	}
});
