/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2026 Leonhard Kargl <leo.kargl@proton.me>
 */

public class Detective.NativeAppMatch : Result {
    public string app_id { get; construct; }
    public string exec { get; construct; }
    public string[] keywords { get; construct; }

    private string[] title_tokens;
    private string[] description_tokens;

    public NativeAppMatch (string app_id, string title, string? description, Icon? icon, string exec, string[] keywords) {
        Object (
            relevancy: 0,
            app_id: app_id,
            title: title,
            description: description,
            icon: icon,
            exec: exec,
            keywords: keywords
        );
    }

    construct {
        title_tokens = title.tokenize_and_fold (null, null);
        description_tokens = description?.tokenize_and_fold (null, null) ?? new string[0];
    }

    public int set_relevancy (Query query) {
        const int title_weight = Relevancy.HIGH;
        const int description_weight = Relevancy.MEDIUM;
        const int keyword_weight = Relevancy.LOW;

        var title_relevancy = Algorithms.fuzzy_relevancy (query.search_tokens, title_tokens, title_weight);
        var description_relevancy = Algorithms.fuzzy_relevancy (query.search_tokens, description_tokens, description_weight);

        int relevancy = int.max (title_relevancy, description_relevancy);

        foreach (var keyword in keywords) {
            relevancy = int.max (relevancy, Algorithms.fuzzy_relevancy (query.search_tokens, { keyword }, keyword_weight));
        }

        this.relevancy = relevancy;

        return relevancy;
    }

    public override async void activate () throws Error {
#if DESKTOP_INTEGRATION
        var desktop_integration = yield DesktopIntegration.get_instance ();
        foreach (var window in yield desktop_integration.get_windows ()) {
            if (window.properties["app-id"].get_string () == app_id) {
                yield desktop_integration.focus_window (window.uid);
                return;
            }
        }
#endif

        var app_info = new DesktopAppInfo (app_id);
        if (app_info != null) {
            app_info.launch (null, null);
        } else {
            Process.spawn_command_line_async ("flatpak-spawn --host " + exec);
        }
    }
}

public class Detective.NativeAppActionMatch : Result {
    public string app_id { get; construct; }
    public string action_name { get; construct; }
    public string exec { get; construct; }
    public string app_title { get; construct; }

    private string[] title_tokens;
    private string[] app_title_tokens;

    public NativeAppActionMatch (string app_id, string action_name, string action_title, string app_title, Icon? icon, string exec) {
        Object (
            relevancy: 0,
            app_id: app_id,
            action_name: action_name,
            title: action_title,
            app_title: app_title,
            description: null,
            icon: icon,
            exec: exec
        );
    }

    construct {
        title_tokens = title.tokenize_and_fold (null, null);
        app_title_tokens = app_title.tokenize_and_fold (null, null);
    }

    public int set_relevancy (Query query) {
        const int title_weight = Relevancy.HIGHEST;
        const int app_title_weight = Relevancy.LOW;

        int relevancy = 0;

        // Match against action title
        relevancy += Algorithms.fuzzy_relevancy (query.search_tokens, title_tokens, title_weight);

        // Match against app title
        relevancy += Algorithms.fuzzy_relevancy (query.search_tokens, app_title_tokens, app_title_weight);

        relevancy = int.min (relevancy, Relevancy.HIGHEST);

        this.relevancy = relevancy;

        return relevancy;
    }

    public override async void activate () throws Error {
        var app_info = new DesktopAppInfo (app_id);
        if (app_info != null) {
            app_info.launch_action (action_name, null);
        } else {
            Process.spawn_command_line_async ("flatpak-spawn --host " + exec);
        }
    }
}

public class Detective.NativeAppsProvider : SearchProvider {
    private Query? query;

    private ListStore list_store;
    private ListStore actions_list_store;

    construct {
        list_store = new ListStore (typeof (NativeAppMatch));
        actions_list_store = new ListStore (typeof (NativeAppActionMatch));

        var cache = AppCache.get_default ();
        cache.apps.items_changed.connect (on_apps_changed);
        on_apps_changed (cache.apps, 0, 0, cache.apps.get_n_items ());
    }

    private void on_apps_changed (ListModel model, uint pos, uint removed, uint added) {
        var added_objects = new Object[added];

        for (uint i = 0; i < added; i++) {
            var app = (App) model.get_item (pos + i);
            added_objects[i] = new NativeAppMatch ("id", app.name, app.description, null, "wow", {});
        }

        list_store.splice (pos, removed, added_objects);
    }

    public override void register_with_aggregator (ResultAggregator aggregator) {
        var filter_list_model = new Gtk.FilterListModel (list_store, new Gtk.CustomFilter ((obj) => {
            var result = (NativeAppMatch) obj;
            return query != null ? result.set_relevancy (query) > 0 : false;
        }));

        var actions_filter_list_model = new Gtk.FilterListModel (actions_list_store, new Gtk.CustomFilter ((obj) => {
            var result = (NativeAppActionMatch) obj;
            return query != null ? result.set_relevancy (query) > 0 : false;
        }));

        aggregator.register_result_type (_("Applications"), Utils.create_sort_and_slice_model (filter_list_model));
        aggregator.register_result_type (_("Application Actions"), Utils.create_sort_and_slice_model (actions_filter_list_model));
    }

    public override void search (Query query, ResultAggregator aggregator) {
        this.query = query;
        list_store.items_changed (0, list_store.n_items, list_store.n_items);
        actions_list_store.items_changed (0, actions_list_store.n_items, actions_list_store.n_items);
    }

    public override void clear () {
        this.query = null;
        list_store.items_changed (0, list_store.n_items, list_store.n_items);
        actions_list_store.items_changed (0, actions_list_store.n_items, actions_list_store.n_items);
    }
}

public static Detective.NativeAppsProvider get_provider () {
    return new Detective.NativeAppsProvider ();
}
