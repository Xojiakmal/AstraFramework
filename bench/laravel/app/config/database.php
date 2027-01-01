<?php

return [
    'default' => 'pgsql',
    'connections' => [
        'pgsql' => [
            'driver' => 'pgsql',
            'host' => '127.0.0.1',
            'port' => 5433,
            'database' => 'bench',
            'username' => 'bench',
            'password' => 'bench',
            'charset' => 'utf8',
            'prefix' => '',
            'search_path' => 'public',
            'sslmode' => 'disable',
            // FPM har so'rovda qayta ulanmasin.
            'options' => [PDO::ATTR_PERSISTENT => true],
        ],
    ],
    'migrations' => ['table' => 'migrations', 'update_date_on_publish' => true],
];
