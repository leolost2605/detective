/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2026 Leonhard Kargl <leo.kargl@proton.me>
 */

public class Detective.CalculatorProvider : SimpleProvider {
    public CalculatorProvider () {
        base (_("Calculation"), true);
    }

    protected override ListModel search_simple (Query query) {
        var results = new ListStore (typeof (Result));

        try {
            var solution = get_solution (query.search_term,  query.cancellable);

            var icon = new ThemedIcon ("accessories-calculator");
            var result = new Result (Relevancy.HIGH, solution, null, icon, null);

            results.append (result);
        } catch (Error e) {
            if (!(e is IOError.FAILED_HANDLED) && !(e is IOError.CANCELLED)) {
                warning ("Error processing %s with math parse: %s", query.search_term, e.message);
            }
        }

        return results;
    }

    private string get_solution (string query_string, Cancellable cancellable) throws Error {
        string[] argv = { "run_mathparse.py", query_string };

        var subprocess = new Subprocess.newv (argv, STDOUT_PIPE | STDERR_SILENCE);

        string result;
        subprocess.communicate_utf8 (null, cancellable, out result, null);

        if (subprocess.get_exit_status () != 0) {
            throw new IOError.FAILED_HANDLED ("No valid solution found");
        }

        return result.strip ();
    }
}

public Detective.CalculatorProvider get_provider () {
    return new Detective.CalculatorProvider ();
}
