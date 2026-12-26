/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2025 Leonhard Kargl <leo.kargl@proton.me>
 */

public abstract class Detective.ThreadedProvider : SearchProvider {
    private AsyncQueue<Query> query_queue;
    private Thread worker_thread;

    construct {
        query_queue = new AsyncQueue<Query> ();
        worker_thread = new Thread<void> ("threaded provider worker", worker_loop);
    }

    private void worker_loop () {
        construct_threaded ();

        while (true) {
            var query = query_queue.pop ();

            if (query.cancelled) {
                continue;
            }

            search_threaded (query);
        }
    }

    protected virtual void construct_threaded () {}

    protected abstract void search_threaded (Query query);

    public override void search (Query query) {
        query_queue.push (query);
    }
}
