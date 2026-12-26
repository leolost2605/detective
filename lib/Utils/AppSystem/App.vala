/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2026 Leonhard Kargl <leo.kargl@proton.me>
 */

public class Detective.App : Object {
    public DesktopAppInfo app_info { private get; construct; }

    public string name { get { return app_info.get_name (); } }
    public string description { get { return app_info.get_description (); } }
    public Icon icon { get { return app_info.get_icon (); } }

    public string[] keywords { get { return app_info.get_keywords (); } }

    public App (DesktopAppInfo app_info) {
        Object (app_info: app_info);
    }

    public void launch () throws Error {
        app_info.launch (null, null);
    }
}
