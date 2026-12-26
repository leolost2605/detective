/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2026 Leonhard Kargl <leo.kargl@proton.me>
 */

/**
 * A simple search provider template. Instead of registering a persistent
 * list model that gets updated continuously this class only provides a
 * `search_simple` method that returns a ListModel containing the search results.
 * This method can optionally be run in a thread.
 */
public abstract class Detective.SimpleProvider : SearchProvider {
    private class Job {
        public SourceFunc callback;
        public Query query;
        public ListModel? result;
    }

    public string name { get; construct; }
    public bool run_in_thread { get; construct; }

    private Gtk.MapListModel map_model;

    private AsyncQueue<Job>? query_queue;
    private Thread? worker_thread;

    protected SimpleProvider (string name, bool run_in_thread) {
        Object (name: name, run_in_thread: run_in_thread);
    }

    construct {
        map_model = new Gtk.MapListModel (null, (obj) => obj);

        if (run_in_thread) {
            query_queue = new AsyncQueue<Job> ();
            worker_thread = new Thread<void> ("threaded provider worker for %s".printf (name), worker_loop);
        }
    }

    public override void register_with_aggregator (ResultAggregator aggregator) {
        aggregator.register_result_type (name, map_model);
    }

    public override void search (Query query) {
        if (run_in_thread) {
            search_in_thread.begin (query);
            return;
        }

        var model = search_simple (query);

        if (query.cancelled) {
            return;
        }

        map_model.model = model;
    }

    protected abstract ListModel search_simple (Query query);

    public override void clear () {
        map_model.model = null;
    }

    private async void search_in_thread (Query query) {
        var job = new Job ();
        job.callback = search_in_thread.callback;
        job.query = query;

        query_queue.push (job);

        yield;

        if (!query.cancelled) {
            map_model.model = job.result;
        }
    }

    private void worker_loop () {
        while (true) {
            var job = query_queue.pop ();

            if (job.query.cancelled) {
                Idle.add_once (() => job.callback ());
                continue;
            }

            job.result = search_simple (job.query);
            Idle.add_once (() => job.callback ());
        }
    }
}
