{**
 * plugins/generic/lorenzoOjsMcp/templates/manage.tpl
 *
 * Copyright (c) 2026 OJSBR (https://ojsbr.com)
 * Distributed under the GNU GPL v3. For full terms see the file docs/COPYING.
 *
 * The management page: credentials, new credential, audit log, connecting a client, settings.
 *}
{extends file="layouts/backend.tpl"}

{block name="page"}
<div class="lorenzoOjsMcp">
	<header class="lorenzoOjsMcp__brand">
		<span class="lorenzoOjsMcp__brandMark" aria-hidden="true">L</span>
		<div class="lorenzoOjsMcp__brandText">
			<h1 class="app__pageHeading lorenzoOjsMcp__brandName">Lorenzo <span class="lorenzoOjsMcp__brandSuffix">OJS MCP</span></h1>
			<p class="lorenzoOjsMcp__brandTagline">{$pageTitle|escape}</p>
		</div>
	</header>
	<p class="lorenzoOjsMcp__intro">{translate key="plugins.generic.lorenzoOjsMcp.intro"}</p>

	{if $ojsUnsupported && $error != $ojsUnsupported}<div class="lorenzoOjsMcp__message lorenzoOjsMcp__message--error" role="alert">{$ojsUnsupported|escape}</div>{/if}
	{if $error}<div class="lorenzoOjsMcp__message lorenzoOjsMcp__message--error" role="alert">{$error|escape}</div>{/if}
	{if $notice}<div class="lorenzoOjsMcp__message lorenzoOjsMcp__message--notice" role="status">{$notice|escape}</div>{/if}

	{if $newToken}
		<div class="lorenzoOjsMcp__token" role="alert">
			<h2>{translate key="plugins.generic.lorenzoOjsMcp.token.title" name=$newCredential->name|escape}</h2>
			<p><strong>{translate key="plugins.generic.lorenzoOjsMcp.token.once"}</strong></p>
			<div class="lorenzoOjsMcp__copy">
				<input type="text" readonly value="{$newToken|escape}" id="lorenzoOjsMcpToken" class="lorenzoOjsMcp__mono" aria-label="{translate key="plugins.generic.lorenzoOjsMcp.token.label"}">
				<button type="button" class="pkpButton" data-lorenzo-ojs-mcp-copy="lorenzoOjsMcpToken">{translate key="plugins.generic.lorenzoOjsMcp.copy"}</button>
			</div>
			<p>{translate key="plugins.generic.lorenzoOjsMcp.token.next"}</p>
		</div>
	{/if}

	<nav class="lorenzoOjsMcp__tabs" aria-label="{$pageTitle|escape}">
		{foreach from=["credentials","create","audit","connect","settings"] item=t}
			{if $t != "settings" || $isManager}
				<a href="{$pageUrl}?tab={$t}" class="lorenzoOjsMcp__tab{if $tab == $t} lorenzoOjsMcp__tab--current{/if}" {if $tab == $t}aria-current="page"{/if}>{translate key="plugins.generic.lorenzoOjsMcp.tab.$t"}</a>
			{/if}
		{/foreach}
	</nav>

	{if $tab == "credentials"}
		<section class="lorenzoOjsMcp__panel">
			<p class="lorenzoOjsMcp__muted">{translate key="plugins.generic.lorenzoOjsMcp.credentials.scope"}</p>
			{if !$rows}
				<p>{translate key="plugins.generic.lorenzoOjsMcp.credentials.none"}</p>
			{else}
				<div class="lorenzoOjsMcp__tableWrap">
				<table class="lorenzoOjsMcp__table">
					<thead><tr>
						<th>{translate key="plugins.generic.lorenzoOjsMcp.field.name"}</th>
						<th>{translate key="plugins.generic.lorenzoOjsMcp.field.status"}</th>
						<th>{translate key="plugins.generic.lorenzoOjsMcp.field.account"}</th>
						<th>{translate key="plugins.generic.lorenzoOjsMcp.field.journals"}</th>
						<th>{translate key="plugins.generic.lorenzoOjsMcp.field.tools"}</th>
						<th>{translate key="plugins.generic.lorenzoOjsMcp.field.token"}</th>
						<th>{translate key="plugins.generic.lorenzoOjsMcp.field.dates"}</th>
						<th><span class="pkp_screen_reader">{translate key="common.actions"}</span></th>
					</tr></thead>
					<tbody>
					{foreach from=$rows item=row}
						{assign var=c value=$row.credential}
						<tr class="lorenzoOjsMcp__row--{$row.status}">
							<td><strong>{$c->name|escape}</strong> <span class="lorenzoOjsMcp__muted">#{$c->id}</span></td>
							<td><span class="lorenzoOjsMcp__badge lorenzoOjsMcp__badge--{$row.status}">{translate key="plugins.generic.lorenzoOjsMcp.status.`$row.status`"}</span>
								{if $c->confirmWrites}<br><span class="lorenzoOjsMcp__muted">{translate key="plugins.generic.lorenzoOjsMcp.confirmWrites.short"}</span>{/if}</td>
							<td>{$row.account|escape}</td>
							<td>{', '|implode:$row.journals|escape}</td>
							<td>{translate key="plugins.generic.lorenzoOjsMcp.toolCount" tools=$row.toolCount writes=$row.writeCount}
								<details><summary>{translate key="plugins.generic.lorenzoOjsMcp.show"}</summary><span class="lorenzoOjsMcp__mono">{', '|implode:$c->tools|escape}</span></details></td>
							<td class="lorenzoOjsMcp__mono">{$c->tokenHint|escape}</td>
							<td class="lorenzoOjsMcp__small">
								{translate key="plugins.generic.lorenzoOjsMcp.createdOn" date=$c->createdAt|escape name=$row.createdBy|escape}<br>
								{if $c->lastUsedAt}{translate key="plugins.generic.lorenzoOjsMcp.lastUsed" date=$c->lastUsedAt|escape}<br>{/if}
								{if $c->expiresAt}{translate key="plugins.generic.lorenzoOjsMcp.expiresOn" date=$c->expiresAt|escape}<br>{/if}
								{if $c->revokedAt}{translate key="plugins.generic.lorenzoOjsMcp.revokedOn" date=$c->revokedAt|escape name=$row.revokedBy|escape}{/if}
							</td>
							<td class="lorenzoOjsMcp__actions">
								{if !$c->revokedAt && $row.permissions.revoke}
									{capture assign=confirmRevoke}{translate key="plugins.generic.lorenzoOjsMcp.revoke.confirm" name=$c->name}{/capture}
									<form method="post" action="{$pageUrl}/revoke" data-lorenzo-ojs-mcp-confirm="{$confirmRevoke|escape}">
										<input type="hidden" name="csrfToken" value="{$csrfToken|escape}">
										<input type="hidden" name="credentialId" value="{$c->id}">
										<button type="submit" class="pkpButton pkpButton--isWarnable">{translate key="plugins.generic.lorenzoOjsMcp.revoke"}</button>
									</form>
								{/if}
								{if !$c->revokedAt && $row.permissions.removeJournal}
									{capture assign=confirmRemove}{translate key="plugins.generic.lorenzoOjsMcp.removeJournal.confirm" name=$c->name}{/capture}
									<form method="post" action="{$pageUrl}/removeJournal" data-lorenzo-ojs-mcp-confirm="{$confirmRemove|escape}">
										<input type="hidden" name="csrfToken" value="{$csrfToken|escape}">
										<input type="hidden" name="credentialId" value="{$c->id}">
										<button type="submit" class="pkpButton">{translate key="plugins.generic.lorenzoOjsMcp.removeJournal"}</button>
									</form>
								{/if}
							</td>
						</tr>
					{/foreach}
					</tbody>
				</table>
				</div>
			{/if}
		</section>
	{/if}

	{if $tab == "create"}
		<section class="lorenzoOjsMcp__panel">
			{if $ojsUnsupported}
				<p>{translate key="plugins.generic.lorenzoOjsMcp.create.blocked"}</p>
			{elseif !$creatableContexts}
				<p>{translate key="plugins.generic.lorenzoOjsMcp.create.noJournals"}</p>
			{else}
			<form method="post" action="{$pageUrl}/create" class="lorenzoOjsMcp__form" autocomplete="off">
				<input type="hidden" name="csrfToken" value="{$csrfToken|escape}">
				<p class="lorenzoOjsMcp__muted">{translate key="plugins.generic.lorenzoOjsMcp.create.account" user=$mcpAccount|escape}</p>

				<label for="lorenzoOjsMcpName">{translate key="plugins.generic.lorenzoOjsMcp.field.name"} *</label>
				<input type="text" id="lorenzoOjsMcpName" name="name" maxlength="255" required value="{$form.name|escape}" placeholder="{translate key="plugins.generic.lorenzoOjsMcp.field.name.placeholder"}">

				<fieldset>
					<legend>{translate key="plugins.generic.lorenzoOjsMcp.field.journals"} *</legend>
					{foreach from=$creatableContexts item=j}
						<label class="lorenzoOjsMcp__check"><input type="checkbox" name="contextIds[]" value="{$j.id}" {if ($form && in_array($j.id, $form.contextIds)) || (!$form && $j.id == $mcpContextId)}checked{/if}> {$j.name|escape} <span class="lorenzoOjsMcp__muted lorenzoOjsMcp__mono">{$j.path|escape}</span></label>
					{/foreach}
				</fieldset>

				<fieldset class="lorenzoOjsMcp__tools">
					<legend>{translate key="plugins.generic.lorenzoOjsMcp.field.tools"} *</legend>
					<p class="lorenzoOjsMcp__muted">{translate key="plugins.generic.lorenzoOjsMcp.tools.help"}</p>
					<p>
						<button type="button" class="pkpButton" data-lorenzo-ojs-mcp-preset="read">{translate key="plugins.generic.lorenzoOjsMcp.preset.read"}</button>
						<button type="button" class="pkpButton" data-lorenzo-ojs-mcp-preset="all">{translate key="plugins.generic.lorenzoOjsMcp.preset.all"}</button>
						<button type="button" class="pkpButton" data-lorenzo-ojs-mcp-preset="none">{translate key="plugins.generic.lorenzoOjsMcp.preset.none"}</button>
					</p>
					{foreach from=$toolGroups key=category item=tools}
						<div class="lorenzoOjsMcp__toolGroup">
							<h3>{translate key="plugins.generic.lorenzoOjsMcp.category.$category"}</h3>
							{if $category == "ojsbr"}<p class="lorenzoOjsMcp__muted lorenzoOjsMcp__small">{translate key="plugins.generic.lorenzoOjsMcp.tools.pluginsHelp"}</p>{/if}
							{foreach from=$tools item=tool}
								<label class="lorenzoOjsMcp__check lorenzoOjsMcp__tool">
									<input type="checkbox" name="tools[]" value="{$tool.name|escape}" data-write="{if $tool.write}1{else}0{/if}" {if $form}{if in_array($tool.name, $form.tools)}checked{/if}{elseif !$tool.write}checked{/if}>
									<span><strong>{$tool.title|escape}</strong> <span class="lorenzoOjsMcp__mono lorenzoOjsMcp__muted">{$tool.name|escape}</span>
									{if !$tool.pluginActive}<span class="lorenzoOjsMcp__badge">{translate key="plugins.generic.lorenzoOjsMcp.tool.pluginInactive" plugin=$tool.plugin|escape}</span>{/if}
									{if $tool.write}<span class="lorenzoOjsMcp__badge lorenzoOjsMcp__badge--{if $tool.destructive}destructive{else}write{/if}">{if $tool.destructive}{translate key="plugins.generic.lorenzoOjsMcp.tool.destructive"}{else}{translate key="plugins.generic.lorenzoOjsMcp.tool.write"}{/if}</span>{/if}
									<br><span class="lorenzoOjsMcp__small">{$tool.description|escape}</span></span>
								</label>
							{/foreach}
						</div>
					{/foreach}
				</fieldset>

				<label class="lorenzoOjsMcp__check"><input type="checkbox" name="confirmWrites" value="1" {if !$form || $form.confirmWrites}checked{/if}> {translate key="plugins.generic.lorenzoOjsMcp.confirmWrites"}</label>
				<p class="lorenzoOjsMcp__muted">{translate key="plugins.generic.lorenzoOjsMcp.confirmWrites.help"}</p>

				<label for="lorenzoOjsMcpExpires">{translate key="plugins.generic.lorenzoOjsMcp.field.expires"}</label>
				<input type="date" id="lorenzoOjsMcpExpires" name="expiresAt" value="{$form.expires|escape}">

				<p><button type="submit" class="pkpButton pkpButton--isPrimary">{translate key="plugins.generic.lorenzoOjsMcp.create.submit"}</button></p>
			</form>
			{/if}
		</section>
	{/if}

	{if $tab == "audit"}
		<section class="lorenzoOjsMcp__panel">
			<p class="lorenzoOjsMcp__muted">{translate key="plugins.generic.lorenzoOjsMcp.audit.help"}</p>
			<form method="get" action="{$pageUrl}" class="lorenzoOjsMcp__filters">
				<input type="hidden" name="tab" value="audit">
				<label>{translate key="plugins.generic.lorenzoOjsMcp.field.credential"}
					<select name="auditCredential"><option value="">—</option>
					{foreach from=$auditCredentials item=ac}<option value="{$ac.id}" {if $auditFilters.credentialId == $ac.id}selected{/if}>#{$ac.id} {$ac.name|escape}</option>{/foreach}
					</select></label>
				<label>{translate key="plugins.generic.lorenzoOjsMcp.field.result"}
					<select name="auditResult"><option value="">—</option>
					{foreach from=["success","preview","denied","invalid","error","unauthenticated","limited"] item=r}<option value="{$r}" {if $auditFilters.result == $r}selected{/if}>{translate key="plugins.generic.lorenzoOjsMcp.result.$r"}</option>{/foreach}
					</select></label>
				<label>{translate key="plugins.generic.lorenzoOjsMcp.field.tool"} <input type="text" name="auditTool" value="{$auditFilters.tool|escape}" size="18"></label>
				<label>{translate key="plugins.generic.lorenzoOjsMcp.field.from"} <input type="date" name="auditFrom" value="{$auditFilters.dateFrom|escape}"></label>
				<label>{translate key="plugins.generic.lorenzoOjsMcp.field.to"} <input type="date" name="auditTo" value="{$auditFilters.dateTo|escape}"></label>
				<button type="submit" class="pkpButton">{translate key="plugins.generic.lorenzoOjsMcp.filter"}</button>
			</form>
			<p>{translate key="plugins.generic.lorenzoOjsMcp.audit.total" total=$auditTotal}</p>
			{if $auditRows}
			<div class="lorenzoOjsMcp__tableWrap">
			<table class="lorenzoOjsMcp__table lorenzoOjsMcp__table--audit">
				<thead><tr>
					<th>{translate key="plugins.generic.lorenzoOjsMcp.field.when"}</th>
					<th>{translate key="plugins.generic.lorenzoOjsMcp.field.credential"}</th>
					<th>{translate key="plugins.generic.lorenzoOjsMcp.field.account"}</th>
					<th>{translate key="plugins.generic.lorenzoOjsMcp.field.journal"}</th>
					<th>{translate key="plugins.generic.lorenzoOjsMcp.field.operation"}</th>
					<th>{translate key="plugins.generic.lorenzoOjsMcp.field.submission"}</th>
					<th>{translate key="plugins.generic.lorenzoOjsMcp.field.result"}</th>
					<th>{translate key="plugins.generic.lorenzoOjsMcp.field.details"}</th>
				</tr></thead>
				<tbody>
				{foreach from=$auditRows item=a}
					{assign var=e value=$a.entry}
					<tr>
						<td class="lorenzoOjsMcp__small">{$e->created_at|escape}<br>{if $e->duration_ms !== null}{$e->duration_ms} ms{/if}</td>
						<td>{if $e->credential_id}#{$e->credential_id}{else}—{/if}</td>
						<td>{$a.account|escape}{if $a.actor}<br><span class="lorenzoOjsMcp__small">{translate key="plugins.generic.lorenzoOjsMcp.audit.by" name=$a.actor|escape}</span>{/if}</td>
						<td>{$a.journal|escape}</td>
						<td class="lorenzoOjsMcp__mono">{if $e->tool}{$e->tool|escape}{else}{$e->event|escape}{/if}</td>
						<td>{if $e->submission_id}{$e->submission_id}{/if}</td>
						<td><span class="lorenzoOjsMcp__badge lorenzoOjsMcp__badge--{$e->result|escape}">{translate key="plugins.generic.lorenzoOjsMcp.result.`$e->result`"}</span>{if $e->error_code}<br><span class="lorenzoOjsMcp__mono lorenzoOjsMcp__small">{$e->error_code|escape}</span>{/if}</td>
						<td class="lorenzoOjsMcp__small">{if $e->message}{$e->message|escape}<br>{/if}{if $a.details}<span class="lorenzoOjsMcp__mono">{$a.details|escape}</span><br>{/if}<span class="lorenzoOjsMcp__muted">{$e->ip|escape} {$e->user_agent|escape|truncate:60}</span></td>
					</tr>
				{/foreach}
				</tbody>
			</table>
			</div>
			{if $auditPages > 1}
				<p class="lorenzoOjsMcp__pager">
				{if $auditPage > 1}<a href="{$pageUrl}?tab=audit&amp;auditPage={$auditPage-1}&amp;auditCredential={$auditFilters.credentialId|escape:url}&amp;auditResult={$auditFilters.result|escape:url}&amp;auditTool={$auditFilters.tool|escape:url}&amp;auditFrom={$auditFilters.dateFrom|escape:url}&amp;auditTo={$auditFilters.dateTo|escape:url}">&larr;</a>{/if}
				{translate key="plugins.generic.lorenzoOjsMcp.page" page=$auditPage pages=$auditPages}
				{if $auditPage < $auditPages}<a href="{$pageUrl}?tab=audit&amp;auditPage={$auditPage+1}&amp;auditCredential={$auditFilters.credentialId|escape:url}&amp;auditResult={$auditFilters.result|escape:url}&amp;auditTool={$auditFilters.tool|escape:url}&amp;auditFrom={$auditFilters.dateFrom|escape:url}&amp;auditTo={$auditFilters.dateTo|escape:url}">&rarr;</a>{/if}
				</p>
			{/if}
			{/if}
		</section>
	{/if}

	{if $tab == "connect"}
		<section class="lorenzoOjsMcp__panel">
			<p>{translate key="plugins.generic.lorenzoOjsMcp.connect.intro"}</p>
			<dl class="lorenzoOjsMcp__endpoints">
				<dt>{translate key="plugins.generic.lorenzoOjsMcp.connect.site"}</dt>
				<dd><code class="lorenzoOjsMcp__mono">{$siteEndpoint|escape}</code></dd>
				<dt>{translate key="plugins.generic.lorenzoOjsMcp.connect.journal"}</dt>
				<dd><code class="lorenzoOjsMcp__mono">{$journalEndpoint|escape}</code></dd>
			</dl>
			<p class="lorenzoOjsMcp__muted">{translate key="plugins.generic.lorenzoOjsMcp.connect.env"}</p>

			<h3>Claude Code</h3>
<pre class="lorenzoOjsMcp__code">export OJS_MCP_TOKEN="ojsmcp_…"
claude mcp add --transport http ojs {$siteEndpoint|escape} \
  --header "Authorization: Bearer $OJS_MCP_TOKEN"</pre>

			<h3>Codex (~/.codex/config.toml)</h3>
<pre class="lorenzoOjsMcp__code">[mcp_servers.ojs]
url = "{$siteEndpoint|escape}"
bearer_token_env_var = "OJS_MCP_TOKEN"</pre>

			<h3>Cursor, VS Code, Windsurf, Gemini CLI (mcp.json)</h3>
<pre class="lorenzoOjsMcp__code">{literal}{
  "mcpServers": {
    "ojs": {
      "type": "http",
      "url": "{/literal}{$siteEndpoint|escape}{literal}",
      "headers": { "Authorization": "Bearer ${OJS_MCP_TOKEN}" }
    }
  }
}{/literal}</pre>

			<h3>Claude Desktop {translate key="plugins.generic.lorenzoOjsMcp.connect.bridge"}</h3>
<pre class="lorenzoOjsMcp__code">{literal}{
  "mcpServers": {
    "ojs": {
      "command": "npx",
      "args": ["-y", "mcp-remote", "{/literal}{$siteEndpoint|escape}{literal}",
               "--header", "Authorization:Bearer ${OJS_MCP_TOKEN}"],
      "env": { "OJS_MCP_TOKEN": "ojsmcp_…" }
    }
  }
}{/literal}</pre>

			<h3>{translate key="plugins.generic.lorenzoOjsMcp.connect.test"}</h3>
<pre class="lorenzoOjsMcp__code">curl -s {$siteEndpoint|escape} \
  -H "Authorization: Bearer $OJS_MCP_TOKEN" \
  -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" \
  -d '{literal}{"jsonrpc":"2.0","id":1,"method":"tools/list"}{/literal}'</pre>
			<p class="lorenzoOjsMcp__muted">{translate key="plugins.generic.lorenzoOjsMcp.connect.headerFallback"}</p>
		</section>
	{/if}

	{if $tab == "settings" && $isManager}
		<section class="lorenzoOjsMcp__panel">
			<form method="post" action="{$pageUrl}/saveSettings" class="lorenzoOjsMcp__form">
				<input type="hidden" name="csrfToken" value="{$csrfToken|escape}">
				<label class="lorenzoOjsMcp__check"><input type="checkbox" name="allowEditors" value="1" {if $settings.allowEditors}checked{/if}> {translate key="plugins.generic.lorenzoOjsMcp.settings.allowEditors"}</label>
				<p class="lorenzoOjsMcp__muted">{translate key="plugins.generic.lorenzoOjsMcp.settings.allowEditors.help"}</p>
				{if $isSiteAdmin}
					<h3>{translate key="plugins.generic.lorenzoOjsMcp.settings.site"}</h3>
					<label for="lorenzoOjsMcpRate">{translate key="plugins.generic.lorenzoOjsMcp.settings.rateLimit"}</label>
					<input type="number" id="lorenzoOjsMcpRate" name="rateLimit" min="0" value="{$settings.rateLimit|escape}">
					<label for="lorenzoOjsMcpFile">{translate key="plugins.generic.lorenzoOjsMcp.settings.maxFileMb"}</label>
					<input type="number" id="lorenzoOjsMcpFile" name="maxFileMb" min="1" max="512" value="{$settings.maxFileMb|escape}">
				{else}
					<p class="lorenzoOjsMcp__muted">{translate key="plugins.generic.lorenzoOjsMcp.settings.siteReadOnly" rate=$settings.rateLimit size=$settings.maxFileMb}</p>
				{/if}
				<p><button type="submit" class="pkpButton pkpButton--isPrimary">{translate key="common.save"}</button></p>
			</form>
		</section>
	{/if}
</div>
{/block}
