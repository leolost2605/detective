/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2026 Leonhard Kargl <leo.kargl@proton.me>
 */

public class Detective.NativeAppResult : Result {
    public App app { get; construct; }

    private string[] title_tokens;
    private string[] description_tokens;

    public NativeAppResult (App app) {
        Object (
            relevancy: 0,
            app: app,
            title: app.name,
            description: app.description,
            icon: app.icon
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

        foreach (var keyword in app.keywords) {
            relevancy = int.max (relevancy, Algorithms.fuzzy_relevancy (query.search_tokens, { keyword }, keyword_weight));
        }

        this.relevancy = relevancy;

        return relevancy;
    }

    public override async void activate () throws Error {
#if DESKTOP_INTEGRATION
        var desktop_integration = yield DesktopIntegration.get_instance ();
        foreach (var window in yield desktop_integration.get_windows ()) {
            if (window.properties["app-id"].get_string () == app.app_id) {
                yield desktop_integration.focus_window (window.uid);
                return;
            }
        }
#endif

        app.launch ();
    }
}
