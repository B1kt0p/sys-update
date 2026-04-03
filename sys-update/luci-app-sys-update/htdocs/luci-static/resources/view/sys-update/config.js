'use strict';
'require view';
'require form';
'require fs';
'require ui';

return view.extend({
    pollTimer: null,

    load: function() {
        return Promise.resolve();
    },

    parseStatus: function(text) {
        var data = {};

        (text || '').split(/\r?\n/).forEach(function(line) {
            var idx = line.indexOf('=');
            if (idx > 0)
                data[line.slice(0, idx)] = line.slice(idx + 1);
        });

        return data;
    },

    updateConsole: function(statusNode, logNode) {
        return Promise.all([
            fs.exec('/usr/bin/sys-update', [ 'status' ]),
            fs.exec('/usr/bin/sys-update', [ 'log' ])
        ]).then(L.bind(function(results) {
            var status = this.parseStatus(results[0].stdout || '');
            var lines = [
                _('State: %s').format(status.state || 'idle'),
                _('Action: %s').format(status.action || '-'),
                _('Code: %s').format(status.code || '-'),
                _('Updated: %s').format(status.updated || '-'),
                _('PID: %s').format(status.pid || '-')
            ];

            statusNode.textContent = lines.join('\n');
            logNode.textContent = (results[1].stdout || '').trim() || _('Log is empty.');
            logNode.scrollTop = logNode.scrollHeight;

            if (status.state === 'running' || status.state === 'starting')
                this.schedulePoll(statusNode, logNode, 1500);
            else
                this.schedulePoll(statusNode, logNode, 5000);
        }, this)).catch(L.bind(function(err) {
            statusNode.textContent = _('Status error: %s').format(err.message);
            this.schedulePoll(statusNode, logNode, 5000);
        }, this));
    },

    schedulePoll: function(statusNode, logNode, delay) {
        if (this.pollTimer)
            window.clearTimeout(this.pollTimer);

        this.pollTimer = window.setTimeout(L.bind(function() {
            this.updateConsole(statusNode, logNode);
        }, this), delay);
    },

    startAction: function(action, button, statusNode, logNode) {
        var args = [ 'start' ];

        if (action)
            args.push(action);

        button.disabled = true;
        button.textContent = _('Starting...');
        logNode.textContent = _('Preparing log...');

        return fs.exec('/usr/bin/sys-update', args)
            .then(L.bind(function(res) {
                var output = ((res.stdout || '') + (res.stderr || '')).trim();

                if (res.code === 0) {
                    ui.addNotification(null,
                        E('p', output || _('Task started. Open console below to watch progress.')),
                        'info');
                } else {
                    ui.addNotification(null,
                        E('p', output || _('Failed to start task. Exit code: %d').format(res.code)),
                        'error');
                }

                return this.updateConsole(statusNode, logNode);
            }, this))
            .catch(function(err) {
                ui.addNotification(null,
                    E('p', _('Execution error: %s').format(err.message)),
                    'error');
            })
            .finally(function() {
                button.disabled = false;
                button.textContent = button.getAttribute('data-label');
            });
    },

    render: function() {
        var m, s, o;
        var self = this;
        var actions = [
            {
                title: _('Upgrade system'),
                description: _('Run system upgrade helpers.'),
                command: 'upgrade',
                button: _('Start upgrade')
            },
            {
                title: _('Install or upgrade podkop'),
                description: _('Run podkop installation or upgrade.'),
                command: 'install',
                button: _('Install podkop')
            },
            {
                title: _('Disable IPv6'),
                description: _('Run the IPv6 disable helper.'),
                command: 'disable',
                button: _('Disable IPv6')
            },
            {
                title: _('Upgrade route'),
                description: _('Download and apply the route configuration.'),
                command: 'route',
                button: _('Upgrade route')
            }
        ];

        m = new form.Map('sys-update', _('Sys Update'),
            _('Configure sys-update and run maintenance actions.'));

        s = m.section(form.NamedSection, 'settings', 'repo', _('Settings'));
        s.addremove = false;

        o = s.option(form.Value, 'url', _('URL'), _('Server URL for updates'));
        o.placeholder = 'https://example.com/api';
        o.rmempty = false;

        o = s.option(form.Value, 'token', _('Token'), _('Authorization token'));
        o.password = true;
        o.rmempty = false;

        return m.render().then(function(mapNode) {
            var statusNode = E('pre', {
                'style': 'white-space: pre-wrap; background: #f5f5f5; padding: 10px; border-radius: 4px; margin: 0;'
            }, _('Loading status...'));
            var logNode = E('pre', {
                'style': 'max-height: 420px; overflow: auto; background: #111; color: #eee; padding: 12px; border-radius: 4px; font-size: 12px; margin: 0;'
            }, _('Log is empty.'));

            var runSection = E('div', { 'class': 'cbi-section' }, [
                E('h3', {}, _('Actions')),
                E('div', { 'class': 'cbi-section-descr' },
                    _('Tasks are started in the background. Use the live console below to watch progress.'))
            ]);

            actions.forEach(function(action) {
                runSection.appendChild(E('div', { 'class': 'cbi-value' }, [
                    E('label', { 'class': 'cbi-value-title' }, action.title),
                    E('div', { 'class': 'cbi-value-field' }, [
                        E('div', { 'style': 'margin-bottom: 0.5rem;' }, action.description),
                        E('button', {
                            'class': 'cbi-button cbi-button-action important',
                            'data-label': action.button,
                            'click': ui.createHandlerFn(this, function(ev) {
                                return self.startAction(action.command, ev.currentTarget, statusNode, logNode);
                            })
                        }, action.button)
                    ])
                ]));
            }, this);

            var logSection = E('div', { 'class': 'cbi-section' }, [
                E('h3', {}, _('Console')),
                E('div', { 'class': 'cbi-section-descr' },
                    _('Live status and combined stdout/stderr from the last sys-update task.')),
                E('div', { 'class': 'cbi-value' }, [
                    E('label', { 'class': 'cbi-value-title' }, _('Status')),
                    E('div', { 'class': 'cbi-value-field' }, [ statusNode ])
                ]),
                E('div', { 'class': 'cbi-value' }, [
                    E('label', { 'class': 'cbi-value-title' }, _('Log')),
                    E('div', { 'class': 'cbi-value-field' }, [ logNode ])
                ]),
                E('div', { 'class': 'right' }, [
                    E('button', {
                        'class': 'btn cbi-button',
                        'click': ui.createHandlerFn(this, function() {
                            return self.updateConsole(statusNode, logNode);
                        })
                    }, _('Refresh'))
                ])
            ]);

            mapNode.insertBefore(runSection, mapNode.lastElementChild);
            mapNode.insertBefore(logSection, mapNode.lastElementChild);
            self.updateConsole(statusNode, logNode);

            return mapNode;
        });
    }
});