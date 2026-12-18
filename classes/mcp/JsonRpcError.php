<?php

/**
 * @file plugins/generic/lorenzoOjsMcp/classes/mcp/JsonRpcError.php
 *
 * Copyright (c) 2026 OJSBR (https://ojsbr.com)
 * Distributed under the GNU GPL v3. For full terms see the file docs/COPYING.
 *
 * @class JsonRpcError
 *
 * @brief A protocol error (unknown tool, malformed parameters), answered as a JSON-RPC error.
 */

namespace APP\plugins\generic\lorenzoOjsMcp\classes\mcp;

use RuntimeException;

class JsonRpcError extends RuntimeException
{
}
