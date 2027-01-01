<?php

namespace App\Http\Controllers;

use App\Models\Fortune;
use App\Models\World;
use Illuminate\Http\Request;

class BenchController extends Controller
{
    public function json()
    {
        return response()->json(['message' => 'Hello, World!']);
    }

    public function db()
    {
        return response()->json(World::find(mt_rand(1, 10000)));
    }

    public function queries(Request $request)
    {
        $rows = [];
        for ($i = (int) $request->query('n', 1); $i > 0; $i--) {
            $rows[] = World::find(mt_rand(1, 10000));
        }

        return response()->json($rows);
    }

    public function fortunes()
    {
        $rows = Fortune::all();
        $extra = new Fortune;
        $extra->id = 0;
        $extra->message = 'Additional fortune added at request time.';
        $rows->add($extra);

        return view('fortunes', ['fortunes' => $rows->sortBy('message')]);
    }

    public function updates(Request $request)
    {
        $rows = [];
        for ($i = (int) $request->query('n', 1); $i > 0; $i--) {
            $row = World::find(mt_rand(1, 10000));
            $row->randomnumber = mt_rand(1, 10000);
            $row->save();
            $rows[] = $row;
        }

        return response()->json($rows);
    }

    public function bulk(Request $request)
    {
        $ids = [];
        while (count($ids) < (int) $request->query('n', 1)) {
            $ids[mt_rand(1, 10000)] = true;
        }
        ksort($ids);
        $rows = [];
        foreach ($ids as $id => $_) {
            $row = World::find($id);
            $row->randomnumber = mt_rand(1, 10000);
            $rows[] = $row;
        }
        World::upsert(array_map(fn ($r) => $r->getAttributes(), $rows), ['id'], ['randomnumber']);

        return response()->json($rows);
    }
}
