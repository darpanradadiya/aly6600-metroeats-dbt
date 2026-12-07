-- Layer datasets get clear names: aly6600_fp3_staging, aly6600_fp3_marts, and so on.
-- This is dbt's default behaviour, written out so the naming rule is visible.
{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- set default_schema = target.schema -%}
    {%- if custom_schema_name is none -%}
        {{ default_schema }}
    {%- else -%}
        {{ default_schema }}_{{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
