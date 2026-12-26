/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2025 Leonhard Kargl <leo.kargl@proton.me>
 */

public class Detective.ResultAggregator : Object {
    /**
     * A model containing all results from all search providers for the current query.
     * The results are grouped in sections by their category where the first section
     * is the section with the result that has the highest relevancy. Within a section
     * the results are also sorted by relevancy descending.
     */
    public Gtk.SectionModel results { get; construct; }

    private ListStore result_types;

    private Gtk.NumericSorter result_type_sorter;

    construct {
        result_types = new ListStore (typeof (ResultType));

        var best_relevancy_expression = new Gtk.PropertyExpression (typeof (ResultType), null, "best-result-relevancy");
        result_type_sorter = new Gtk.NumericSorter (best_relevancy_expression) {
            sort_order = DESCENDING
        };

        var result_type_sort_model = new Gtk.SortListModel (result_types, result_type_sorter);

        var results_model = new Gtk.MapListModel (result_type_sort_model, (obj) => {
            return ((ResultType) obj).results;
        });

        results = new Gtk.FlattenListModel (results_model);
    }

    public void register_result_type (string name, ListModel results) {
        var result_type = new ResultType (name, results);

        register_result_type_full (result_type);
    }

    /**
     * Currently only future proofing. If ResultType gets new properties
     * the type along with this method can be made public.
     */
    internal void register_result_type_full (ResultType result_type) {
        result_type.notify["best-result-relevancy"].connect (() => result_type_sorter.changed (DIFFERENT));

        result_types.append (result_type);
    }
}
