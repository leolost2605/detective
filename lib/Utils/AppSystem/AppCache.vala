/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2026 Leonhard Kargl <leo.kargl@proton.me>
 */

public class Detective.AppCache : Object {
    private ListStore _apps;
    public ListModel apps { get { return _apps; } }

    private static AppCache? instance;

    private HashTable<string, App> apps_by_id;

    private AppCache () { }

    construct {
        _apps = new ListStore (typeof (App));
        apps_by_id = new HashTable<string, App> (str_hash, str_equal);

        load.begin ();
    }

    public static AppCache get_default () {
        if (instance == null) {
            instance = new AppCache ();
        }

        return instance;
    }

    private async void load () {
        var infos = AppInfo.get_all ();

        foreach (var info in infos) {
            if (info.get_id () in apps_by_id) {
                continue;
            }

            if (!(info is DesktopAppInfo)) {
                continue;
            }

            var desktop_app_info = (DesktopAppInfo) info;

            if (!desktop_app_info.should_show ()) {
                continue;
            }

            _apps.append (new App ((DesktopAppInfo) info));
        }
    }
}
