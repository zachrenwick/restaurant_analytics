{% materialization semantic_view, adapter='snowflake' %}

  {%- set target_relation = this.incorporate(type='view') -%}
  {%- set create_or_alter = config.get('create_or_alter', false) -%}
  {%- set copy_grants = config.get('copy_grants', false) -%}

  {{ run_hooks(pre_hooks) }}

  {%- call statement('main') -%}
    {%- if create_or_alter -%}
      CREATE OR ALTER SEMANTIC VIEW {{ target_relation }}
    {%- else -%}
      CREATE OR REPLACE SEMANTIC VIEW {{ target_relation }}
      {%- if copy_grants %} COPY GRANTS{% endif %}
    {%- endif %}
    {{ sql }}
  {%- endcall -%}

  {{ run_hooks(post_hooks) }}

  {{ return({'relations': [target_relation]}) }}

{% endmaterialization %}
