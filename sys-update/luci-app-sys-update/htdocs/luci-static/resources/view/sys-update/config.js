'use strict';
'require view';
'require form';
'require fs';
'require ui';

return view.extend({
    load: function() {
        return Promise.resolve();
    },

    render: function() {
        var m, s, o;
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
                command: null,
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
            var runSection = E('div', { 'class': 'cbi-section' }, [
                E('h3', {}, _('Actions')),
                E('div', { 'class': 'cbi-section-descr' },
                    _('Run sys-update commands directly from LuCI.'))
            ]);

            actions.forEach(function(action) {
                runSection.appendChild(E('div', { 'class': 'cbi-value' }, [
                    E('label', { 'class': 'cbi-value-title' }, action.title),
                    E('div', { 'class': 'cbi-value-field' }, [
                        E('div', { 'style': 'margin-bottom: 0.5rem;' }, action.description),
                        E('button', {
                            'class': 'cbi-button cbi-button-action important',
                            'click': function(ev) {
                                var btn = ev.target;
                                var args = action.command ? [ action.command ] : [];

                                btn.disabled = true;
                                btn.textContent = _('Running...');

                                fs.exec('/usr/bin/sys-update', args)
                                    .then(function(res) {
                                        var output = (res.stdout || '') + (res.stderr || '');

                                        if (res.code === 0) {
                                            ui.addNotification(null,
                                                E('p', _('Command completed successfully.')),
                                                'info');
                                        } else {
                                            ui.addNotification(null,
                                                E('p', _('Command failed. Exit code: %d').format(res.code)),
                                                'error');
                                        }

                                        if (output.trim()) {
                                            ui.showModal(_('Command output'), [
                                                E('pre', {
                                                    'style': 'max-height: 400px; overflow: auto; background: #f5f5f5; padding: 10px; border-radius: 4px; font-size: 12px;'
                                                }, output),
                                                E('div', { 'class': 'right' }, [
                                                    E('button', {
                                                        'class': 'btn cbi-button',
                                                        'click': ui.hideModal
                                                    }, _('Close'))
                                                ])
                                            ]);
                                        }
                                    })
                                    .catch(function(err) {
                                        ui.addNotification(null,
                                            E('p', _('Execution error: %s').format(err.message)),
                                            'error');
                                    })
                                    .finally(function() {
                                        btn.disabled = false;
                                        btn.textContent = action.button;
                                    });
                            }
                        }, action.button)
                    ])
                ]));
            });

            mapNode.insertBefore(runSection, mapNode.lastElementChild);

            return mapNode;
        });
    }
});