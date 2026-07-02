-- 切换模式
SET SCHEMA 'qhdata_stxz_agile_analysis';

-- 1. analysis_default_modules
CREATE TABLE analysis_default_modules (
  id BIGSERIAL PRIMARY KEY,
  type INT NOT NULL,
  shape INT NOT NULL,
  analysis_directories_objs_id BIGINT NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_analysis_default_modules_idx_qhdata_stxz_agile_analys_924b22 ON analysis_default_modules (analysis_directories_objs_id);

-- 2. analysis_directories_objs
CREATE TABLE analysis_directories_objs (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(180) NOT NULL,
  type SMALLINT DEFAULT NULL,
  parent_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  is_shared INT NOT NULL DEFAULT 0,
  priority BIGINT NOT NULL DEFAULT 0,
  status SMALLINT DEFAULT 1,
  template_config TEXT,
  using_at SMALLINT DEFAULT 1,
  old_id BIGINT DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_analysis_directories_objs_idx_qhdata_stxz_agile_analy_4f6411 ON analysis_directories_objs (parent_id);

-- 3. analysis_index_systems
CREATE TABLE analysis_index_systems (
  id BIGSERIAL PRIMARY KEY,
  index_system_id BIGINT NOT NULL,
  analysis_directories_objs_id BIGINT DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  is_default SMALLINT NOT NULL DEFAULT 0
);

CREATE INDEX idx_analysis_index_systems_idx_qhdata_stxz_agile_analysis_a2de10 ON analysis_index_systems (analysis_directories_objs_id);

-- 4. analysis_indexes
CREATE TABLE analysis_indexes (
  id BIGSERIAL PRIMARY KEY,
  index_id BIGINT NOT NULL,
  index_type INT NOT NULL,
  using_at INT NOT NULL DEFAULT 1,
  page_config TEXT,
  analysis_directories_objs_id BIGINT NOT NULL,
  status SMALLINT NOT NULL DEFAULT 1,
  user_id BIGINT NOT NULL,
  override_page_config TEXT,
  is_changed INT NOT NULL DEFAULT 0,
  module_updated SMALLINT DEFAULT 0,
  old_id BIGINT DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  custom_id BIGINT DEFAULT 0,
  default_area VARCHAR(255) DEFAULT NULL
);

CREATE INDEX idx_qhdata_stxz_agile_analysis_analysis_indexes_index_id ON analysis_indexes (index_id);

-- 5. analysis_indexes_override_page_configs
CREATE TABLE analysis_indexes_override_page_configs (
  id BIGSERIAL PRIMARY KEY,
  object_id BIGINT NOT NULL,
  object_type SMALLINT NOT NULL,
  override_page_config TEXT,
  analysis_indexes_id BIGINT NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 6. analysis_modules
CREATE TABLE analysis_modules (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(45) NOT NULL,
  type INT NOT NULL,
  is_changed INT NOT NULL DEFAULT 0,
  using_at INT NOT NULL DEFAULT 1,
  is_original INT NOT NULL DEFAULT 0,
  cal_method INT NOT NULL DEFAULT 1,
  status INT NOT NULL DEFAULT 1,
  analysis_modules_indexes_id BIGINT NOT NULL,
  module_config TEXT,
  index_id BIGINT NOT NULL,
  show_config TEXT,
  user_id BIGINT NOT NULL,
  analysis_directories_objs_id BIGINT DEFAULT NULL,
  occur_period_field VARCHAR(50) DEFAULT NULL,
  old_module_id BIGINT DEFAULT NULL,
  is_dynamic_collected INT DEFAULT 0,
  old_id BIGINT DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  is_show_label INT DEFAULT NULL
);

-- 7. analysis_modules_show_configs
CREATE TABLE analysis_modules_show_configs (
  id BIGSERIAL PRIMARY KEY,
  object_id BIGINT NOT NULL,
  object_type SMALLINT NOT NULL,
  show_config TEXT,
  analysis_modules_id BIGINT NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_analysis_modules_show_configs_idx_qhdata_stxz_agile_a_19a7d4 ON analysis_modules_show_configs (analysis_modules_id);

-- 8. analysis_override_configs
CREATE TABLE analysis_override_configs (
  id BIGSERIAL PRIMARY KEY,
  object_id BIGINT NOT NULL,
  object_type SMALLINT NOT NULL,
  config TEXT,
  config_from_id BIGINT NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  config_from_type SMALLINT DEFAULT NULL
);

CREATE INDEX analysis_override_configs_index1 ON analysis_override_configs (object_id, object_type, config_from_id, config_from_type);

-- 9. analysis_user_view_index_system_update_records_log
CREATE TABLE analysis_user_view_index_system_update_records_log (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT DEFAULT NULL,
  system_id BIGINT DEFAULT NULL,
  view_time TIMESTAMP NULL DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 切换模式
SET SCHEMA 'qhdata_stxz_data_restaurant';

-- 10. application_classify_manage
CREATE TABLE application_classify_manage (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(100) DEFAULT NULL,
  priority BIGINT DEFAULT 0,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_application_classify_manage_idx_qhdata_stxz_data_rest_516e3e ON application_classify_manage (id, priority);

-- 11. application_manage
CREATE TABLE application_manage (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(128) NOT NULL,
  description VARCHAR(128) NOT NULL,
  clicks INT DEFAULT 0,
  source SMALLINT NOT NULL,
  thematic_id BIGINT DEFAULT NULL,
  app_url TEXT,
  cover_image_url TEXT,
  all_visible SMALLINT DEFAULT NULL,
  label_id BIGINT NOT NULL,
  all_visible_time TIMESTAMP NULL DEFAULT NULL,
  priority BIGINT DEFAULT 0,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  created_by BIGINT DEFAULT NULL,
  last_modified_by BIGINT DEFAULT NULL,
  deleted_by BIGINT DEFAULT NULL
);

CREATE INDEX idx_application_manage_idx_qhdata_stxz_data_restaurant_ap_4e794d ON application_manage (id, priority);

-- 12. application_user_permission
CREATE TABLE application_user_permission (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL,
  application_id BIGINT NOT NULL,
  status SMALLINT NOT NULL DEFAULT 0,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 13. application_user_record
CREATE TABLE application_user_record (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL,
  application_id BIGINT NOT NULL,
  status SMALLINT NOT NULL DEFAULT 0,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 切换模式
SET SCHEMA 'qhdata_stxz_dms';

-- 14. dms_db
CREATE TABLE dms_db (
  id BIGSERIAL PRIMARY KEY,
  instance_id BIGINT NOT NULL,
  name VARCHAR(255) DEFAULT NULL,
  status SMALLINT DEFAULT NULL,
  user_id BIGINT DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  schema_name VARCHAR(255) DEFAULT NULL
);

-- 15. dms_db_auth
CREATE TABLE dms_db_auth (
  id BIGSERIAL PRIMARY KEY,
  instance_id BIGINT NOT NULL,
  db_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  tag_flag SMALLINT DEFAULT NULL,
  visible_table VARCHAR(255) DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 16. dms_db_manager
CREATE TABLE dms_db_manager (
  id BIGSERIAL PRIMARY KEY,
  instance_id BIGINT NOT NULL,
  db_id BIGINT NOT NULL,
  manager_id BIGINT NOT NULL,
  user_id BIGINT DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 17. dms_field
CREATE TABLE dms_field (
  id BIGSERIAL PRIMARY KEY,
  table_id BIGINT NOT NULL,
  db_id BIGINT NOT NULL,
  instance_id BIGINT NOT NULL,
  name VARCHAR(255) DEFAULT NULL,
  comments VARCHAR(100) DEFAULT NULL,
  data_type VARCHAR(10) DEFAULT NULL,
  user_id BIGINT DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 18. dms_instance
CREATE TABLE dms_instance (
  id BIGSERIAL PRIMARY KEY,
  type VARCHAR(50) NOT NULL,
  name VARCHAR(127) DEFAULT NULL,
  driver_class VARCHAR(255) DEFAULT NULL,
  ip VARCHAR(255) DEFAULT NULL,
  port INT DEFAULT NULL,
  username VARCHAR(127) DEFAULT NULL,
  password VARCHAR(255) DEFAULT NULL,
  status SMALLINT DEFAULT NULL,
  sync_status SMALLINT DEFAULT NULL,
  user_id BIGINT DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 19. dms_table
CREATE TABLE dms_table (
  id BIGSERIAL PRIMARY KEY,
  instance_id BIGINT NOT NULL,
  db_id BIGINT NOT NULL,
  name VARCHAR(255) DEFAULT NULL,
  comments VARCHAR(255) DEFAULT NULL,
  user_id BIGINT DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 20. dms_table_filter
CREATE TABLE dms_table_filter (
  id BIGSERIAL PRIMARY KEY,
  table_id BIGINT NOT NULL,
  filter_id BIGINT NOT NULL,
  user_id BIGINT DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 切换模式
SET SCHEMA 'qhdata_stxz_forms';

-- 21. drill_down_group
CREATE TABLE drill_down_group (
  id BIGSERIAL PRIMARY KEY,
  form_id BIGINT DEFAULT NULL,
  template_id BIGINT DEFAULT NULL,
  name VARCHAR(50) DEFAULT NULL,
  level_config TEXT,
  copy_from BIGINT DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_qhdata_stxz_forms_drill_down_group_form_id ON drill_down_group (form_id);
CREATE INDEX idx_qhdata_stxz_forms_drill_down_group_template_id ON drill_down_group (template_id);

-- 22. dynamic_resource
CREATE TABLE dynamic_resource (
  id BIGSERIAL PRIMARY KEY,
  resource_id BIGINT NOT NULL,
  condition TEXT,
  condition_hash VARCHAR(255) DEFAULT NULL,
  static_text TEXT,
  status SMALLINT DEFAULT NULL,
  expired_time TIMESTAMP NULL DEFAULT NULL,
  time_granule SMALLINT DEFAULT NULL,
  option_date TEXT,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  UNIQUE (id)
);

CREATE INDEX idx_dynamic_resource_resource_id ON dynamic_resource (resource_id);

-- 23. filter_conditions
CREATE TABLE filter_conditions (
  id BIGSERIAL PRIMARY KEY,
  obj_id BIGINT NOT NULL,
  template_id BIGINT NOT NULL,
  concat_type SMALLINT NOT NULL DEFAULT 1,
  operation VARCHAR(15) DEFAULT '',
  range_end VARCHAR(1) DEFAULT NULL,
  field VARCHAR(50) DEFAULT NULL,
  filter_type SMALLINT DEFAULT 0,
  range_begin VARCHAR(50) DEFAULT NULL,
  compare_value TEXT,
  obj_type SMALLINT NOT NULL,
  user_id BIGINT NOT NULL,
  config_json VARCHAR(255) DEFAULT NULL,
  copy_from BIGINT DEFAULT NULL,
  field_id BIGINT DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX condition_template ON filter_conditions (template_id, obj_id);

-- 24. form
CREATE TABLE form (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(50) NOT NULL,
  parent_id BIGINT NOT NULL,
  status SMALLINT DEFAULT 0,
  template_config TEXT,
  form_data TEXT,
  user_id BIGINT NOT NULL,
  type SMALLINT DEFAULT NULL,
  edit_data TEXT,
  refresh_type SMALLINT DEFAULT 0,
  refresh_day INT DEFAULT 1,
  last_fresh_time TIMESTAMP NULL DEFAULT NULL,
  template_id BIGINT DEFAULT 0,
  version INT DEFAULT 1,
  priority BIGINT NOT NULL DEFAULT 0,
  manager_id BIGINT NOT NULL DEFAULT 0,
  message VARCHAR(255) DEFAULT '',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  detail_id BIGINT DEFAULT 0,
  temporary_data SMALLINT DEFAULT 0,
  drill_down_config TEXT,
  crosstab_special_config TEXT
);

CREATE INDEX idx_form_user_id ON form (user_id, status);
CREATE INDEX idx_form_template_id ON form (template_id);

-- 25. form_dynamic
CREATE TABLE form_dynamic (
  id BIGSERIAL PRIMARY KEY,
  status SMALLINT NOT NULL DEFAULT 0,
  form_id BIGINT NOT NULL DEFAULT 0,
  form_condition_hash VARCHAR(256) DEFAULT NULL,
  dynamic_condition VARCHAR(2048) DEFAULT NULL,
  form_data TEXT,
  expired_time TIMESTAMP NULL DEFAULT NULL,
  message VARCHAR(255) DEFAULT '',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  drill_down_config TEXT,
  crosstab_special_config TEXT
);

CREATE INDEX idx_form_dynamic_form_id ON form_dynamic (form_id);

-- 26. form_share
CREATE TABLE form_share (
  id BIGSERIAL PRIMARY KEY,
  form_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  parent_id BIGINT NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 27. template
CREATE TABLE template (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(45) NOT NULL,
  parent_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  priority BIGINT NOT NULL DEFAULT 0,
  manager_id BIGINT NOT NULL,
  type SMALLINT DEFAULT NULL,
  table_ids VARCHAR(120) DEFAULT NULL,
  instance_id BIGINT DEFAULT NULL,
  db_name VARCHAR(120) DEFAULT NULL,
  table_name VARCHAR(120) DEFAULT NULL,
  sort_group_id BIGINT DEFAULT NULL,
  form_name VARCHAR(50) DEFAULT NULL,
  table_left_corner_name VARCHAR(50) DEFAULT NULL,
  copy_from BIGINT DEFAULT NULL,
  crosstab_lock SMALLINT DEFAULT 0,
  crosstab_special_config TEXT,
  level_group_display_type tinyint NOT NULL DEFAULT 0,
  web_config TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_qhdata_stxz_forms_template_parent_id ON template (parent_id);

-- 28. template_bak
CREATE TABLE template_bak (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(45) NOT NULL,
  parent_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  priority BIGINT NOT NULL DEFAULT 0,
  manager_id BIGINT NOT NULL,
  type SMALLINT DEFAULT NULL,
  table_ids VARCHAR(120) DEFAULT NULL,
  instance_id BIGINT DEFAULT NULL,
  db_name VARCHAR(120) DEFAULT NULL,
  table_name VARCHAR(120) DEFAULT NULL,
  sort_group_id BIGINT DEFAULT NULL,
  form_name VARCHAR(50) DEFAULT NULL,
  table_left_corner_name VARCHAR(50) DEFAULT NULL,
  copy_from BIGINT DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_qhdata_stxz_forms_template_bak_parent_id ON template_bak (parent_id);

-- 29. template_derived
CREATE TABLE template_derived (
  id BIGSERIAL PRIMARY KEY,
  template_id BIGINT DEFAULT NULL,
  formula TEXT,
  name VARCHAR(120) NOT NULL DEFAULT '',
  format_type SMALLINT DEFAULT NULL,
  form_extra TEXT,
  copy_from BIGINT DEFAULT NULL,
  is_show_thousand SMALLINT DEFAULT NULL,
  period_config VARCHAR(50) DEFAULT NULL,
  copy_from_template BIGINT DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  unit VARCHAR(50) DEFAULT NULL,
  sort SMALLINT DEFAULT 0,
  empty_string_convert VARCHAR(10) DEFAULT NULL,
  field_desc VARCHAR(600) DEFAULT NULL,
  forewarning TEXT
);

-- 30. template_derived_param
CREATE TABLE template_derived_param (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(45) NOT NULL,
  column_id BIGINT NOT NULL,
  aggregate_type SMALLINT DEFAULT NULL,
  data_type SMALLINT DEFAULT NULL,
  data_config TEXT,
  derived_id BIGINT DEFAULT NULL,
  column_name VARCHAR(200) DEFAULT NULL,
  copy_from BIGINT DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 31. template_group
CREATE TABLE template_group (
  id BIGSERIAL PRIMARY KEY,
  template_id BIGINT NOT NULL,
  column_name VARCHAR(150) DEFAULT NULL,
  column_id BIGINT DEFAULT NULL,
  dimension_type SMALLINT NOT NULL,
  value_type SMALLINT DEFAULT NULL,
  group_display_extra TEXT,
  group_name VARCHAR(150) DEFAULT NULL,
  total_column_position SMALLINT DEFAULT 0,
  sort_type SMALLINT DEFAULT 0,
  sort_values TEXT,
  node_type SMALLINT DEFAULT NULL,
  parent_id BIGINT DEFAULT NULL,
  index_id BIGINT DEFAULT NULL,
  priority INT NOT NULL DEFAULT 0,
  user_id BIGINT DEFAULT NULL,
  group_display_type SMALLINT DEFAULT NULL,
  show_group_name SMALLINT DEFAULT NULL,
  total_column_name VARCHAR(50) DEFAULT NULL,
  copy_from BIGINT DEFAULT NULL,
  total_column_uni_key varchar(128) DEFAULT NULL,
  total_column_aggregation tinyint DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  node_hash VARCHAR(10) DEFAULT NULL,
  is_drill_down_group SMALLINT DEFAULT 0,
  index_label SMALLINT DEFAULT 0
);

CREATE INDEX idx_qhdata_stxz_forms_template_group_index_id ON template_group (index_id);

-- 32. template_group2
CREATE TABLE template_group2 (
  id BIGSERIAL PRIMARY KEY,
  template_id BIGINT NOT NULL,
  column_name VARCHAR(50) DEFAULT NULL,
  column_id BIGINT DEFAULT NULL,
  dimension_type SMALLINT NOT NULL,
  value_type SMALLINT DEFAULT NULL,
  group_display_extra TEXT,
  group_name VARCHAR(50) DEFAULT NULL,
  sort_type SMALLINT DEFAULT 0,
  sort_values TEXT,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  node_type SMALLINT DEFAULT NULL,
  parent_id BIGINT DEFAULT NULL,
  index_id BIGINT DEFAULT NULL,
  priority INT NOT NULL DEFAULT 0,
  user_id BIGINT DEFAULT NULL,
  group_display_type SMALLINT DEFAULT NULL,
  show_group_name SMALLINT DEFAULT NULL,
  copy_from BIGINT DEFAULT NULL,
  total_column_extra TEXT,
  total_column_from BIGINT DEFAULT NULL
);

-- 33. template_index
CREATE TABLE template_index (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(150) NOT NULL,
  obj_name VARCHAR(120) NOT NULL,
  obj_id BIGINT NOT NULL,
  quick_cal_type SMALLINT DEFAULT NULL,
  user_id BIGINT NOT NULL,
  aggregate_type SMALLINT DEFAULT NULL,
  format_type SMALLINT NOT NULL DEFAULT 1,
  is_show_thousand SMALLINT DEFAULT 0,
  index_type SMALLINT DEFAULT NULL,
  total_column_position SMALLINT NOT NULL DEFAULT 0,
  unit_name VARCHAR(50) DEFAULT NULL,
  template_id BIGINT NOT NULL,
  form_extra TEXT,
  quick_cal_extra VARCHAR(255) DEFAULT NULL,
  period_config VARCHAR(255) DEFAULT NULL,
  copy_from BIGINT DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  unit VARCHAR(50) DEFAULT NULL,
  sort SMALLINT DEFAULT 0,
  empty_string_convert VARCHAR(10) DEFAULT NULL,
  field_desc VARCHAR(600) DEFAULT NULL,
  forewarning TEXT
);

CREATE INDEX idx_qhdata_stxz_forms_template_index_template_id ON template_index (template_id);

-- 34. template_result_column
CREATE TABLE template_result_column (
  id BIGSERIAL PRIMARY KEY,
  template_id BIGINT DEFAULT NULL,
  index_id BIGINT DEFAULT NULL,
  group_id BIGINT DEFAULT NULL,
  column_id BIGINT DEFAULT NULL,
  column_name VARCHAR(120) DEFAULT NULL,
  show_name VARCHAR(120) DEFAULT NULL,
  form_id BIGINT DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 35. template_share
CREATE TABLE template_share (
  id BIGSERIAL PRIMARY KEY,
  template_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  parent_id BIGINT NOT NULL DEFAULT 0
);

-- 切换模式
SET SCHEMA 'qhdata_stxz_graph';

-- 36. drill_down_group
CREATE TABLE drill_down_group (
  id BIGSERIAL PRIMARY KEY,
  collection_id BIGINT DEFAULT NULL,
  name VARCHAR(50) DEFAULT NULL,
  level_config TEXT,
  copy_from BIGINT DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_qhdata_stxz_graph_drill_down_group_collection_id ON drill_down_group (collection_id);

-- 37. filter_conditions
CREATE TABLE filter_conditions (
  id BIGSERIAL PRIMARY KEY,
  obj_id BIGINT NOT NULL,
  template_id BIGINT NOT NULL,
  concat_type SMALLINT NOT NULL DEFAULT 1,
  operation VARCHAR(15) DEFAULT '',
  range_end VARCHAR(1) DEFAULT NULL,
  field VARCHAR(50) DEFAULT NULL,
  filter_type SMALLINT DEFAULT 0,
  range_begin VARCHAR(50) DEFAULT NULL,
  compare_value TEXT,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  obj_type SMALLINT NOT NULL,
  user_id BIGINT NOT NULL,
  config_json VARCHAR(255) DEFAULT NULL,
  copy_from BIGINT DEFAULT NULL,
  field_id BIGINT DEFAULT 0
);

CREATE INDEX condition_template ON filter_conditions (template_id, obj_id);

-- 38. graph
CREATE TABLE graph (
  id BIGSERIAL PRIMARY KEY,
  parent_id BIGINT NOT NULL,
  status SMALLINT DEFAULT 0,
  template_config TEXT,
  graph_data TEXT,
  user_id BIGINT NOT NULL,
  graph_type SMALLINT DEFAULT NULL,
  edit_data TEXT,
  refresh_type SMALLINT DEFAULT 0,
  refresh_day INT DEFAULT 1,
  last_fresh_time TIMESTAMP NULL DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  template_id BIGINT DEFAULT 0,
  version INT DEFAULT 1,
  priority BIGINT NOT NULL DEFAULT 0,
  manager_id BIGINT NOT NULL DEFAULT 0,
  message VARCHAR(255) DEFAULT '',
  detail_type CHAR(10) DEFAULT NULL,
  style_config TEXT,
  function_config TEXT,
  collection_id BIGINT DEFAULT NULL,
  drill_down_config TEXT,
  force_refresh SMALLINT DEFAULT 0,
  detail_id BIGINT DEFAULT NULL,
  replace_data_source_copy SMALLINT DEFAULT 0
);

CREATE INDEX graph_user_id ON graph (user_id, status);

-- 39. graph_collection
CREATE TABLE graph_collection (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(45) NOT NULL,
  parent_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  priority BIGINT NOT NULL DEFAULT 0,
  manager_id BIGINT NOT NULL,
  type SMALLINT DEFAULT NULL,
  table_ids VARCHAR(120) DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  instance_id BIGINT DEFAULT NULL,
  db_name VARCHAR(120) DEFAULT NULL,
  table_name VARCHAR(120) DEFAULT NULL,
  sort_group_id BIGINT DEFAULT NULL,
  graph_name VARCHAR(50) DEFAULT NULL,
  table_left_corner_name VARCHAR(50) DEFAULT NULL,
  copy_from BIGINT DEFAULT NULL,
  replace_data_source_copy SMALLINT DEFAULT 0,
  temporary_data SMALLINT DEFAULT 0
);

CREATE INDEX graph_collection_parent_id ON graph_collection (parent_id);

-- 40. graph_dynamic
CREATE TABLE graph_dynamic (
  id BIGSERIAL PRIMARY KEY,
  status SMALLINT NOT NULL DEFAULT 0,
  graph_id BIGINT NOT NULL DEFAULT 0,
  graph_condition_hash VARCHAR(256) DEFAULT NULL,
  dynamic_condition VARCHAR(2048) DEFAULT NULL,
  graph_data TEXT,
  expired_time TIMESTAMP NULL DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  message VARCHAR(255) DEFAULT '',
  drill_down_config TEXT,
  force_refresh SMALLINT DEFAULT 0
);

CREATE INDEX idx_graph_dynamic_graph_id ON graph_dynamic (graph_id);

-- 41. graph_share
CREATE TABLE graph_share (
  id BIGSERIAL PRIMARY KEY,
  graph_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  parent_id BIGINT NOT NULL DEFAULT 0
);

-- 42. occur_period_convert
CREATE TABLE occur_period_convert (
  id BIGSERIAL PRIMARY KEY,
  collection_id BIGINT NOT NULL,
  type SMALLINT NOT NULL,
  column_id BIGINT NOT NULL,
  column_name VARCHAR(50) NOT NULL,
  copy_from BIGINT DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_qhdata_stxz_graph_occur_period_convert_collection_id ON occur_period_convert (collection_id);

-- 43. template
CREATE TABLE template (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(45) NOT NULL,
  parent_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  priority BIGINT NOT NULL DEFAULT 0,
  manager_id BIGINT NOT NULL,
  type SMALLINT DEFAULT NULL,
  table_ids VARCHAR(120) DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  instance_id BIGINT DEFAULT NULL,
  db_name VARCHAR(120) DEFAULT NULL,
  table_name VARCHAR(120) DEFAULT NULL,
  sort_group_id BIGINT DEFAULT NULL,
  graph_name VARCHAR(50) DEFAULT NULL,
  table_left_corner_name VARCHAR(50) DEFAULT NULL,
  copy_from BIGINT DEFAULT NULL,
  collection_id CHAR(10) DEFAULT NULL,
  field_union_config CHAR(10) DEFAULT NULL,
  graph_type VARCHAR(50) DEFAULT NULL,
  graph_config TEXT,
  auto_refresh SMALLINT DEFAULT NULL,
  replace_data_source_copy SMALLINT DEFAULT 0,
  child_tag_name VARCHAR(150) DEFAULT NULL
);

CREATE INDEX graph_parent_id ON template (parent_id);

-- 44. template_derived
CREATE TABLE template_derived (
  id BIGSERIAL PRIMARY KEY,
  template_id BIGINT DEFAULT NULL,
  formula TEXT,
  name VARCHAR(120) NOT NULL DEFAULT '',
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  format_type SMALLINT DEFAULT NULL,
  form_extra TEXT,
  copy_from BIGINT DEFAULT NULL,
  is_show_thousand SMALLINT DEFAULT NULL,
  period_config VARCHAR(50) DEFAULT NULL,
  copy_from_template BIGINT DEFAULT NULL,
  collection_id BIGINT DEFAULT NULL,
  is_show_unit SMALLINT DEFAULT 0,
  unit_position SMALLINT DEFAULT 1,
  unit_name VARCHAR(50) DEFAULT NULL
);

-- 45. template_derived_param
CREATE TABLE template_derived_param (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(45) NOT NULL,
  column_id BIGINT NOT NULL,
  aggregate_type SMALLINT DEFAULT NULL,
  data_type SMALLINT DEFAULT NULL,
  data_config TEXT,
  derived_id BIGINT DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  column_name VARCHAR(200) DEFAULT NULL,
  copy_from BIGINT DEFAULT NULL
);

-- 46. template_group
CREATE TABLE template_group (
  id BIGSERIAL PRIMARY KEY,
  template_id BIGINT NOT NULL,
  column_name VARCHAR(150) DEFAULT NULL,
  column_id BIGINT DEFAULT NULL,
  dimension_type SMALLINT NOT NULL,
  value_type SMALLINT DEFAULT NULL,
  group_display_extra TEXT,
  group_name VARCHAR(150) DEFAULT NULL,
  total_column_position SMALLINT DEFAULT 0,
  sort_type SMALLINT DEFAULT 0,
  sort_values TEXT,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  node_type SMALLINT DEFAULT NULL,
  parent_id BIGINT DEFAULT NULL,
  index_id BIGINT DEFAULT NULL,
  priority INT NOT NULL DEFAULT 0,
  user_id BIGINT DEFAULT NULL,
  group_display_type SMALLINT DEFAULT NULL,
  show_group_name SMALLINT DEFAULT NULL,
  total_column_name VARCHAR(50) DEFAULT NULL,
  copy_from BIGINT DEFAULT NULL,
  is_drill_down_group SMALLINT DEFAULT 0,
  index_label SMALLINT DEFAULT 0,
  child_tags TEXT
);

CREATE INDEX idx_qhdata_stxz_graph_template_group_index_id ON template_group (index_id);

-- 47. template_group_copy
CREATE TABLE template_group_copy (
  id BIGSERIAL PRIMARY KEY,
  template_id BIGINT NOT NULL,
  column_name VARCHAR(50) DEFAULT NULL,
  column_id BIGINT DEFAULT NULL,
  dimension_type SMALLINT NOT NULL,
  value_type SMALLINT DEFAULT NULL,
  group_display_extra TEXT,
  group_name VARCHAR(50) DEFAULT NULL,
  total_column_position SMALLINT DEFAULT 0,
  sort_type SMALLINT DEFAULT 0,
  sort_values TEXT,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  node_type SMALLINT DEFAULT NULL,
  parent_id BIGINT DEFAULT NULL,
  index_id BIGINT DEFAULT NULL,
  priority INT NOT NULL DEFAULT 0,
  user_id BIGINT DEFAULT NULL,
  group_display_type SMALLINT DEFAULT NULL,
  show_group_name SMALLINT DEFAULT NULL,
  total_column_name VARCHAR(50) DEFAULT NULL,
  copy_from BIGINT DEFAULT NULL
);

-- 48. template_index
CREATE TABLE template_index (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(150) NOT NULL,
  obj_name VARCHAR(120) NOT NULL,
  obj_id BIGINT NOT NULL,
  quick_cal_type SMALLINT DEFAULT NULL,
  user_id BIGINT NOT NULL,
  aggregate_type SMALLINT DEFAULT NULL,
  format_type SMALLINT NOT NULL DEFAULT 1,
  is_show_thousand SMALLINT DEFAULT 0,
  index_type SMALLINT DEFAULT NULL,
  total_column_position SMALLINT NOT NULL DEFAULT 0,
  unit_name VARCHAR(50) DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  template_id BIGINT NOT NULL,
  form_extra TEXT,
  quick_cal_extra VARCHAR(255) DEFAULT NULL,
  period_config VARCHAR(255) DEFAULT NULL,
  copy_from BIGINT DEFAULT NULL,
  is_show_unit SMALLINT DEFAULT 0,
  unit_position SMALLINT DEFAULT 1
);

-- 49. template_share
CREATE TABLE template_share (
  id BIGSERIAL PRIMARY KEY,
  template_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  parent_id BIGINT NOT NULL DEFAULT 0
);

-- 切换模式
SET SCHEMA 'qhdata_stxz_index';

-- 50. TABLE_1
CREATE TABLE TABLE_1 (
  COLUMN_1 CHAR(10) NOT NULL,
  COLUMN_2 VARCHAR(30) DEFAULT NULL,
  COLUMN_3 VARCHAR(50) DEFAULT NULL,
  COLUMN_4 VARCHAR(127) DEFAULT NULL,
  PRIMARY KEY (COLUMN_1)
);

-- 51. index_conditions
CREATE TABLE index_conditions (
  id BIGSERIAL PRIMARY KEY,
  index_id BIGINT DEFAULT NULL,
  concat_type SMALLINT NOT NULL DEFAULT 1,
  operation VARCHAR(15) DEFAULT '0',
  range_end VARCHAR(1) DEFAULT '',
  field VARCHAR(50) DEFAULT NULL,
  filter_type SMALLINT DEFAULT 0,
  range_begin VARCHAR(50) DEFAULT NULL,
  compare_value TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  field_data_type VARCHAR(100) DEFAULT NULL
);

CREATE INDEX idx_qhdata_stxz_index_index_conditions_index_id ON index_conditions (index_id);

-- 52. index_custom
CREATE TABLE index_custom (
  id BIGSERIAL PRIMARY KEY,
  direct_id BIGINT NOT NULL,
  foreign_id BIGINT NOT NULL,
  type SMALLINT DEFAULT 1,
  index_id BIGINT DEFAULT NULL,
  info TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  copy_from BIGINT DEFAULT NULL,
  custom_hash VARCHAR(50) DEFAULT NULL
);

CREATE INDEX idx_qhdata_stxz_index_index_custom_direct_id_foreign_id ON index_custom (direct_id, foreign_id);

-- 53. index_derive_relate
CREATE TABLE index_derive_relate (
  id BIGSERIAL PRIMARY KEY,
  index_id INT NOT NULL,
  child_id INT NOT NULL,
  status SMALLINT NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_qhdata_stxz_index_index_derive_relate_index_id ON index_derive_relate (index_id);

-- 54. index_dynamic
CREATE TABLE index_dynamic (
  id BIGSERIAL PRIMARY KEY,
  status VARCHAR(20) NOT NULL DEFAULT '0',
  params TEXT,
  index_data TEXT,
  expired_time TIMESTAMP NULL DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  message VARCHAR(255) DEFAULT '',
  version INT DEFAULT NULL,
  param_hash VARCHAR(256) NOT NULL,
  CONSTRAINT param_hash UNIQUE (param_hash)
);

-- 55. index_field
CREATE TABLE index_field (
  id BIGSERIAL PRIMARY KEY,
  index_name VARCHAR(1000) NOT NULL,
  index_system_id INT NOT NULL,
  index_type SMALLINT NOT NULL DEFAULT 1,
  instance_id BIGINT NOT NULL DEFAULT 0,
  table_show_name VARCHAR(1000) NOT NULL DEFAULT '',
  table_name VARCHAR(1000) DEFAULT NULL,
  column_show_name VARCHAR(1000) DEFAULT NULL,
  column_name VARCHAR(1000) DEFAULT NULL,
  column_type VARCHAR(50) DEFAULT NULL,
  fetching_method SMALLINT DEFAULT NULL,
  status_method SMALLINT DEFAULT NULL,
  display_method SMALLINT DEFAULT NULL,
  aggregation_method SMALLINT DEFAULT NULL,
  display_format SMALLINT DEFAULT NULL,
  unit SMALLINT DEFAULT NULL,
  decimal_places INT DEFAULT NULL,
  is_show_thousand SMALLINT DEFAULT NULL,
  feb_show SMALLINT DEFAULT NULL,
  index_description VARCHAR(500) DEFAULT NULL,
  is_deleted SMALLINT DEFAULT 0,
  user_id BIGINT DEFAULT NULL,
  derived_cal_formula TEXT,
  derivedextra TEXT,
  derived_level SMALLINT DEFAULT 0,
  filter_conditions TEXT,
  index_version INT DEFAULT NULL,
  is_show_data SMALLINT DEFAULT 0,
  show_columns TEXT,
  cal VARCHAR(50) DEFAULT NULL,
  dur VARCHAR(50) DEFAULT NULL,
  table_id BIGINT DEFAULT NULL,
  is_same_period SMALLINT DEFAULT NULL,
  show_data_num INT DEFAULT 10,
  is_derived_param SMALLINT DEFAULT 0,
  derived_foreign SMALLINT DEFAULT 0,
  column_id BIGINT DEFAULT 0,
  data_level SMALLINT DEFAULT 3,
  db_name VARCHAR(200) DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  show_unit VARCHAR(50) DEFAULT NULL,
  related_period INT NOT NULL DEFAULT 0,
  is_related_period SMALLINT NOT NULL DEFAULT 0,
  is_abs_value SMALLINT DEFAULT 0,
  fast_property_type SMALLINT DEFAULT 0,
  custom_area VARCHAR(300) DEFAULT NULL,
  is_custom_area SMALLINT DEFAULT 0
);

CREATE INDEX idx_qhdata_stxz_index_index_field_index_system_id_user_id ON index_field (index_system_id, user_id);

-- 56. index_property
CREATE TABLE index_property (
  id BIGSERIAL PRIMARY KEY,
  field VARCHAR(50) DEFAULT NULL,
  type SMALLINT DEFAULT NULL,
  expression VARCHAR(255) DEFAULT NULL,
  field_name VARCHAR(50) DEFAULT NULL,
  display_format SMALLINT DEFAULT NULL,
  unit SMALLINT DEFAULT NULL,
  decimal_places SMALLINT DEFAULT NULL,
  is_show_thousand SMALLINT DEFAULT NULL,
  index_id BIGINT DEFAULT NULL,
  is_selected SMALLINT DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  show_unit VARCHAR(200) DEFAULT NULL
);

CREATE INDEX idx_qhdata_stxz_index_index_property_index_id ON index_property (index_id);

-- 57. index_system
CREATE TABLE index_system (
  id BIGSERIAL PRIMARY KEY,
  system_name VARCHAR(200) NOT NULL DEFAULT '',
  user_id BIGINT NOT NULL DEFAULT 0,
  manager_id BIGINT DEFAULT 0,
  index_amount INT NOT NULL DEFAULT 0,
  version_id INT DEFAULT 1,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  source_type SMALLINT NOT NULL DEFAULT 0
);

CREATE INDEX idx_qhdata_stxz_index_index_system_system_name ON index_system (system_name);

-- 58. index_system_direct
CREATE TABLE index_system_direct (
  id BIGSERIAL PRIMARY KEY,
  index_system_id BIGINT DEFAULT NULL,
  parent_id BIGINT DEFAULT 0,
  index_id BIGINT DEFAULT 0,
  sort_order INT DEFAULT 0,
  user_id BIGINT NOT NULL,
  index_type SMALLINT DEFAULT NULL,
  type SMALLINT DEFAULT NULL,
  "level" SMALLINT DEFAULT NULL,
  title VARCHAR(150) DEFAULT NULL,
  is_deleted SMALLINT DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_index_system_direct_idx_qhdata_stxz_index_index_syste_952b63 ON index_system_direct (index_system_id, user_id);

-- 59. index_system_permission
CREATE TABLE index_system_permission (
  id BIGSERIAL PRIMARY KEY,
  index_system_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  permission INT DEFAULT NULL,
  is_deleted SMALLINT DEFAULT NULL,
  version_view SMALLINT DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_index_system_permission_idx_qhdata_stxz_index_index_s_b7f941 ON index_system_permission (index_system_id, user_id);

-- 60. index_system_version_record
CREATE TABLE index_system_version_record (
  id BIGSERIAL PRIMARY KEY,
  index_system_id BIGINT NOT NULL DEFAULT 0,
  user_id BIGINT NOT NULL DEFAULT 0,
  content TEXT,
  user_name VARCHAR(50) DEFAULT NULL,
  last_content TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_index_system_version_record_idx_qhdata_stxz_index_ind_85ef89 ON index_system_version_record (index_system_id);

-- 切换模式
SET SCHEMA 'qhdata_stxz_infrastructure';

-- 61. infrastructure_collection
CREATE TABLE infrastructure_collection (
  id BIGSERIAL PRIMARY KEY,
  module SMALLINT NOT NULL DEFAULT 0,
  type SMALLINT NOT NULL DEFAULT 0,
  depth SMALLINT NOT NULL DEFAULT 0,
  user_id BIGINT NOT NULL DEFAULT 0,
  user_real_name VARCHAR(128) NOT NULL DEFAULT '',
  push_content_id BIGINT NOT NULL DEFAULT 0,
  content_group_id BIGINT NOT NULL DEFAULT 0,
  content_ids VARCHAR(255) NOT NULL DEFAULT '',
  label_ids VARCHAR(512) NOT NULL DEFAULT '',
  relation_id BIGINT NOT NULL DEFAULT 0,
  parent_id BIGINT NOT NULL DEFAULT 0,
  name VARCHAR(128) NOT NULL DEFAULT '',
  cover VARCHAR(255) NOT NULL DEFAULT '',
  chain VARCHAR(255) NOT NULL DEFAULT '',
  source VARCHAR(255) NOT NULL DEFAULT '',
  extra VARCHAR(255) DEFAULT '',
  priority INT NOT NULL DEFAULT 0,
  from_user_id BIGINT NOT NULL DEFAULT 0,
  from_user_real_name VARCHAR(128) NOT NULL DEFAULT '',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_infrastructure_collection_user_id ON infrastructure_collection (user_id);

-- 62. infrastructure_collection_label
CREATE TABLE infrastructure_collection_label (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL DEFAULT 0,
  label_name VARCHAR(64) NOT NULL DEFAULT '',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_infrastructure_collection_label_user_id_label_name ON infrastructure_collection_label (user_id, label_name);

-- 63. infrastructure_collection_label_relation
CREATE TABLE infrastructure_collection_label_relation (
  id BIGSERIAL PRIMARY KEY,
  collection_id BIGINT NOT NULL DEFAULT 0,
  label_id BIGINT NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_infrastructure_collection_label_relation_collection_id ON infrastructure_collection_label_relation (collection_id);

-- 64. infrastructure_content
CREATE TABLE infrastructure_content (
  id BIGSERIAL PRIMARY KEY,
  module SMALLINT NOT NULL DEFAULT 0,
  type SMALLINT NOT NULL DEFAULT 0,
  resource_type SMALLINT NOT NULL DEFAULT 0,
  is_dynamic_data SMALLINT NOT NULL DEFAULT 0,
  usage_times INT NOT NULL DEFAULT 0,
  content_group_id BIGINT NOT NULL DEFAULT 0,
  relation_id BIGINT NOT NULL DEFAULT 0,
  user_id BIGINT NOT NULL DEFAULT 0,
  content_data TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  sequence SMALLINT NOT NULL DEFAULT 0
);

CREATE INDEX idx_infrastructure_content_user_id ON infrastructure_content (user_id);

-- 65. infrastructure_content_creation
CREATE TABLE infrastructure_content_creation (
  id BIGSERIAL PRIMARY KEY,
  module SMALLINT NOT NULL DEFAULT 0,
  type SMALLINT DEFAULT NULL,
  enable_status SMALLINT NOT NULL DEFAULT 0,
  cover_type SMALLINT DEFAULT 0,
  audit_status SMALLINT DEFAULT 0,
  content_group_id BIGINT NOT NULL DEFAULT 0,
  content_id BIGINT NOT NULL DEFAULT 0,
  push_content_id BIGINT NOT NULL DEFAULT 0,
  relation_id BIGINT NOT NULL DEFAULT 0,
  user_id BIGINT NOT NULL DEFAULT 0,
  label_ids VARCHAR(128) DEFAULT '',
  way_more VARCHAR(128) DEFAULT NULL,
  title VARCHAR(255) NOT NULL DEFAULT '',
  cover VARCHAR(256) DEFAULT '',
  postscript VARCHAR(512) DEFAULT '',
  content_ids VARCHAR(256) DEFAULT NULL,
  pushed_at TIMESTAMP NULL DEFAULT NULL,
  headline_version SMALLINT NOT NULL DEFAULT 1,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  version_id BIGINT NOT NULL DEFAULT 0,
  label_type_id BIGINT DEFAULT NULL,
  version_msg SMALLINT DEFAULT NULL
);

-- 66. infrastructure_content_creation_extra
CREATE TABLE infrastructure_content_creation_extra (
  id BIGSERIAL PRIMARY KEY,
  content_creation_id BIGINT NOT NULL DEFAULT 0,
  cover_config TEXT,
  to_users TEXT,
  to_users_for_restaurant TEXT,
  to_user_areas TEXT,
  to_user_label_ids TEXT,
  content_of_areas TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 67. infrastructure_content_likes
CREATE TABLE infrastructure_content_likes (
  id BIGSERIAL PRIMARY KEY,
  status SMALLINT NOT NULL DEFAULT 0,
  push_content_id BIGINT NOT NULL DEFAULT 0,
  from_user_id BIGINT NOT NULL DEFAULT 0,
  user_id BIGINT NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_infrastructure_content_likes_push_content_id ON infrastructure_content_likes (push_content_id);
CREATE INDEX idx_infrastructure_content_likes_from_user_id ON infrastructure_content_likes (from_user_id);

-- 68. infrastructure_content_statistics
CREATE TABLE infrastructure_content_statistics (
  id BIGSERIAL PRIMARY KEY,
  modules SMALLINT NOT NULL DEFAULT 0,
  statistics INT NOT NULL DEFAULT 0,
  content_id BIGINT NOT NULL DEFAULT 0,
  content_group_id BIGINT NOT NULL DEFAULT 0,
  relation_id BIGINT NOT NULL DEFAULT 0,
  relation_name VARCHAR(256) NOT NULL DEFAULT '',
  content_created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT idx_infrastructure_content_statistics_uni_qhdata_stxz_inf_090664 UNIQUE (modules, relation_id, content_id)
);

CREATE INDEX idx_infrastructure_content_statistics_idx_qhdata_stxz_inf_ed675e ON infrastructure_content_statistics (content_group_id);
CREATE INDEX idx_qhdata_stxz_infrastructure_content_statistics_content_id ON infrastructure_content_statistics (content_id);

-- 69. infrastructure_filter
CREATE TABLE infrastructure_filter (
  id BIGSERIAL PRIMARY KEY,
  type SMALLINT NOT NULL,
  function_json TEXT NOT NULL,
  filter_field BIGINT DEFAULT NULL,
  user_id BIGINT DEFAULT NULL,
  name VARCHAR(50) DEFAULT NULL,
  filter_fields VARCHAR(50) DEFAULT NULL,
  module VARCHAR(50) DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL
);

-- 70. infrastructure_followers
CREATE TABLE infrastructure_followers (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL,
  to_user_id BIGINT NOT NULL,
  unread INT NOT NULL DEFAULT 0,
  info_updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_qhdata_stxz_infrastructure_followers_user_id ON infrastructure_followers (user_id);
CREATE INDEX idx_qhdata_stxz_infrastructure_followers_to_user_id ON infrastructure_followers (to_user_id);

-- 71. infrastructure_message
CREATE TABLE infrastructure_message (
  id BIGSERIAL PRIMARY KEY,
  module SMALLINT NOT NULL DEFAULT 0,
  scene VARCHAR(8) NOT NULL DEFAULT '',
  type SMALLINT NOT NULL DEFAULT 0,
  relation_id BIGINT NOT NULL DEFAULT 0,
  push_content_id BIGINT NOT NULL DEFAULT 0,
  user_id BIGINT NOT NULL DEFAULT 0,
  user_real_name VARCHAR(128) NOT NULL DEFAULT '',
  routing VARCHAR(128) NOT NULL DEFAULT '',
  subject VARCHAR(128) NOT NULL DEFAULT '',
  details VARCHAR(512) NOT NULL DEFAULT '',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_infrastructure_message_user_id ON infrastructure_message (user_id);
CREATE INDEX idx_infrastructure_message_push_content_id ON infrastructure_message (push_content_id);

-- 72. infrastructure_message_record
CREATE TABLE infrastructure_message_record (
  id BIGSERIAL PRIMARY KEY,
  message_id BIGINT NOT NULL DEFAULT 0,
  to_user_id BIGINT NOT NULL DEFAULT 0,
  user_id BIGINT NOT NULL DEFAULT 0,
  user_real_name VARCHAR(128) NOT NULL DEFAULT '',
  mark_read_at TIMESTAMP NULL DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_infrastructure_message_record_message_id ON infrastructure_message_record (message_id);
CREATE INDEX idx_infrastructure_message_record_user_id ON infrastructure_message_record (to_user_id);

-- 73. infrastructure_message_template
CREATE TABLE infrastructure_message_template (
  id BIGSERIAL PRIMARY KEY,
  type SMALLINT NOT NULL DEFAULT 0,
  scene VARCHAR(8) NOT NULL DEFAULT '',
  subject VARCHAR(128) NOT NULL DEFAULT '',
  details VARCHAR(512) NOT NULL DEFAULT '',
  CONSTRAINT scene UNIQUE (scene)
);

-- 74. infrastructure_monitor_device_info
CREATE TABLE infrastructure_monitor_device_info (
  id BIGSERIAL PRIMARY KEY,
  report_id VARCHAR(128) DEFAULT NULL,
  app_id VARCHAR(128) DEFAULT NULL,
  app_version VARCHAR(64) DEFAULT NULL,
  event_id VARCHAR(128) DEFAULT NULL,
  event_type VARCHAR(64) DEFAULT NULL,
  page_path VARCHAR(1000) DEFAULT NULL,
  event_timestamp BIGINT DEFAULT NULL,
  session_id VARCHAR(128) DEFAULT NULL,
  user_id BIGINT DEFAULT NULL,
  user_name VARCHAR(100) DEFAULT NULL,
  device_memory INT DEFAULT NULL,
  hardware_concurrency INT DEFAULT NULL,
  language VARCHAR(32) DEFAULT NULL,
  network_type VARCHAR(32) DEFAULT NULL,
  os VARCHAR(64) DEFAULT NULL,
  pixel_ratio DECIMAL(6,2) DEFAULT NULL,
  screen VARCHAR(64) DEFAULT NULL,
  user_agent VARCHAR(500) DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  CONSTRAINT CONS134240351 UNIQUE (id)
);

-- 75. infrastructure_monitor_user_click_actions
CREATE TABLE infrastructure_monitor_user_click_actions (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT DEFAULT NULL,
  user_name VARCHAR(100) DEFAULT NULL,
  ip_addr VARCHAR(30) DEFAULT NULL,
  device_info VARCHAR(300) DEFAULT NULL,
  event_type VARCHAR(50) DEFAULT NULL,
  function_name VARCHAR(200) DEFAULT NULL,
  module VARCHAR(200) DEFAULT NULL,
  page_name VARCHAR(200) DEFAULT NULL,
  click_element VARCHAR(100) DEFAULT NULL,
  content_name VARCHAR(300) DEFAULT NULL,
  click_time TIMESTAMP NULL DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  env VARCHAR(200) DEFAULT NULL,
  ip_to_region VARCHAR(200) DEFAULT NULL
);

-- 76. infrastructure_monitor_user_view_actions
CREATE TABLE infrastructure_monitor_user_view_actions (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT DEFAULT NULL,
  user_name VARCHAR(50) DEFAULT NULL,
  ip_addr VARCHAR(30) DEFAULT NULL,
  device_info VARCHAR(300) DEFAULT NULL,
  event_type VARCHAR(50) DEFAULT NULL,
  function_name VARCHAR(200) DEFAULT NULL,
  module VARCHAR(200) DEFAULT NULL,
  page_name VARCHAR(200) DEFAULT NULL,
  tab VARCHAR(300) DEFAULT NULL,
  stay_duration INT DEFAULT NULL,
  start_time TIMESTAMP NULL DEFAULT NULL,
  end_time TIMESTAMP NULL DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  env VARCHAR(200) DEFAULT NULL,
  ip_to_region VARCHAR(200) DEFAULT NULL,
  event_id VARCHAR(100) DEFAULT NULL,
  status SMALLINT DEFAULT NULL
);

-- 77. infrastructure_permission
CREATE TABLE infrastructure_permission (
  id SERIAL PRIMARY KEY,
  from_user BIGINT NOT NULL,
  to_user BIGINT NOT NULL,
  module_id BIGINT NOT NULL,
  type SMALLINT NOT NULL,
  extra VARCHAR(255) DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  module VARCHAR(45) NOT NULL,
  relation_id BIGINT NOT NULL DEFAULT 0
);

CREATE INDEX key_to_user ON infrastructure_permission (to_user, module_id, module);

-- 78. infrastructure_public_label
CREATE TABLE infrastructure_public_label (
  id BIGSERIAL PRIMARY KEY,
  label_name VARCHAR(50) NOT NULL DEFAULT '',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  priority BIGINT DEFAULT NULL,
  type_id BIGINT DEFAULT NULL
);

-- 79. infrastructure_public_label_type
CREATE TABLE infrastructure_public_label_type (
  id BIGSERIAL PRIMARY KEY,
  type VARCHAR(150) DEFAULT NULL,
  user_identity SMALLINT DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 80. infrastructure_push_content
CREATE TABLE infrastructure_push_content (
  id BIGSERIAL PRIMARY KEY,
  module SMALLINT NOT NULL DEFAULT 0,
  scene SMALLINT NOT NULL DEFAULT 0,
  scene_of_message VARCHAR(8) NOT NULL DEFAULT '',
  type SMALLINT NOT NULL DEFAULT 0,
  way SMALLINT NOT NULL DEFAULT 0,
  likes INT NOT NULL DEFAULT 0,
  comments INT NOT NULL DEFAULT 0,
  number_of_read INT NOT NULL DEFAULT 0,
  content_group_id BIGINT NOT NULL DEFAULT 0,
  content_ids VARCHAR(255) NOT NULL DEFAULT '',
  label_ids VARCHAR(512) NOT NULL DEFAULT '',
  relation_id BIGINT NOT NULL DEFAULT 0,
  user_id BIGINT NOT NULL DEFAULT 0,
  user_real_name VARCHAR(128) NOT NULL DEFAULT '',
  title VARCHAR(128) NOT NULL DEFAULT '',
  remark VARCHAR(512) NOT NULL DEFAULT '',
  cover VARCHAR(255) NOT NULL DEFAULT '',
  postscript VARCHAR(512) NOT NULL DEFAULT '',
  is_dynamic_data SMALLINT DEFAULT 0,
  audit_status SMALLINT DEFAULT NULL,
  extra VARCHAR(255) NOT NULL DEFAULT '',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  sent SMALLINT NOT NULL DEFAULT 1,
  way_type SMALLINT DEFAULT NULL,
  number_of_shared INT NOT NULL DEFAULT 0,
  number_of_retransmission INT NOT NULL DEFAULT 0,
  way_more VARCHAR(128) DEFAULT NULL,
  operation_time TIMESTAMP NULL DEFAULT NULL,
  relation_group_id BIGINT DEFAULT NULL,
  label_type_id BIGINT DEFAULT NULL
);

CREATE INDEX idx_infrastructure_push_content_user_id ON infrastructure_push_content (user_id);
CREATE INDEX idx_infrastructure_push_content_relation_id ON infrastructure_push_content (relation_id);
CREATE INDEX idx_infrastructure_push_content_way ON infrastructure_push_content (way);
CREATE INDEX idx_infrastructure_push_content_created_at ON infrastructure_push_content (created_at);

-- 81. infrastructure_push_content_comments
CREATE TABLE infrastructure_push_content_comments (
  id BIGSERIAL PRIMARY KEY,
  push_content_id BIGINT NOT NULL DEFAULT 0,
  user_id BIGINT NOT NULL DEFAULT 0,
  user_real_name VARCHAR(128) NOT NULL DEFAULT '',
  reply_id BIGINT NOT NULL DEFAULT 0,
  comments VARCHAR(512) NOT NULL DEFAULT '',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  reply_user_real_name CHAR(128) DEFAULT NULL
);

CREATE INDEX infrastructure_push_content_comments_push_content_id ON infrastructure_push_content_comments (push_content_id);

-- 82. infrastructure_push_content_copy
CREATE TABLE infrastructure_push_content_copy (
  id BIGSERIAL PRIMARY KEY,
  module SMALLINT NOT NULL DEFAULT 0,
  scene SMALLINT NOT NULL DEFAULT 0,
  scene_of_message VARCHAR(8) NOT NULL DEFAULT '',
  type SMALLINT NOT NULL DEFAULT 0,
  way SMALLINT NOT NULL DEFAULT 0,
  likes INT NOT NULL DEFAULT 0,
  comments INT NOT NULL DEFAULT 0,
  number_of_read INT NOT NULL DEFAULT 0,
  content_group_id BIGINT NOT NULL DEFAULT 0,
  content_ids VARCHAR(256) NOT NULL DEFAULT '',
  label_ids VARCHAR(512) NOT NULL DEFAULT '',
  relation_id BIGINT NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  user_id BIGINT NOT NULL DEFAULT 0,
  user_real_name VARCHAR(128) NOT NULL DEFAULT '',
  title VARCHAR(128) NOT NULL DEFAULT '',
  remark VARCHAR(512) NOT NULL DEFAULT '',
  cover VARCHAR(256) NOT NULL DEFAULT '',
  postscript VARCHAR(512) NOT NULL DEFAULT '',
  is_dynamic_data SMALLINT DEFAULT 0,
  audit_status SMALLINT DEFAULT NULL,
  extra VARCHAR(256) NOT NULL DEFAULT '',
  sent SMALLINT NOT NULL DEFAULT 1,
  way_type SMALLINT DEFAULT NULL,
  number_of_shared INT NOT NULL DEFAULT 0,
  number_of_retransmission INT NOT NULL DEFAULT 0
);

-- 83. infrastructure_push_content_extra
CREATE TABLE infrastructure_push_content_extra (
  id BIGSERIAL PRIMARY KEY,
  push_content_id BIGINT NOT NULL DEFAULT 0,
  routing_of_message VARCHAR(255) DEFAULT NULL,
  user_department_name VARCHAR(255) DEFAULT NULL,
  to_users TEXT,
  to_user_areas TEXT,
  to_user_label_ids TEXT,
  to_users_for_restaurant TEXT,
  content_of_areas TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 84. infrastructure_push_content_extra_new
CREATE TABLE infrastructure_push_content_extra_new (
  id BIGSERIAL PRIMARY KEY,
  push_content_id BIGINT NOT NULL DEFAULT 0,
  routing_of_message VARCHAR(255) DEFAULT NULL,
  user_department_name VARCHAR(255) DEFAULT NULL,
  to_users VARCHAR(2048) DEFAULT NULL,
  to_user_areas VARCHAR(2048) DEFAULT NULL,
  to_user_label_ids VARCHAR(2048) DEFAULT NULL,
  to_users_for_restaurant VARCHAR(2048) DEFAULT NULL,
  content_of_areas VARCHAR(2048) DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 85. infrastructure_push_content_label_relation
CREATE TABLE infrastructure_push_content_label_relation (
  id BIGSERIAL PRIMARY KEY,
  push_content_id BIGINT NOT NULL DEFAULT 0,
  label_id BIGINT NOT NULL DEFAULT 0
);

CREATE INDEX idx_infrastructure_push_content_label_relation_push_content_id ON infrastructure_push_content_label_relation (push_content_id);

-- 86. infrastructure_push_content_likes
CREATE TABLE infrastructure_push_content_likes (
  id BIGSERIAL PRIMARY KEY,
  status SMALLINT NOT NULL DEFAULT 0,
  push_content_id BIGINT NOT NULL DEFAULT 0,
  from_user_id BIGINT NOT NULL DEFAULT 0,
  user_id BIGINT NOT NULL DEFAULT 0,
  user_real_name VARCHAR(128) NOT NULL DEFAULT '',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_infrastructure_push_content_likes_push_content_id ON infrastructure_push_content_likes (push_content_id);
CREATE INDEX idx_infrastructure_push_content_likes_from_user_id ON infrastructure_push_content_likes (from_user_id);

-- 87. infrastructure_push_content_read
CREATE TABLE infrastructure_push_content_read (
  id BIGSERIAL PRIMARY KEY,
  push_content_id BIGINT NOT NULL DEFAULT 0,
  from_user_id BIGINT NOT NULL DEFAULT 0,
  user_id BIGINT NOT NULL DEFAULT 0,
  user_real_name VARCHAR(128) NOT NULL DEFAULT '',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  ip_address VARCHAR(255) DEFAULT NULL
);

CREATE INDEX idx_infrastructure_push_content_read_push_content_id ON infrastructure_push_content_read (push_content_id);
CREATE INDEX idx_infrastructure_push_content_read_from_user_id ON infrastructure_push_content_read (from_user_id);

-- 88. infrastructure_push_content_record
CREATE TABLE infrastructure_push_content_record (
  id BIGSERIAL PRIMARY KEY,
  type SMALLINT NOT NULL DEFAULT 0,
  push_content_id BIGINT NOT NULL DEFAULT 0,
  content_group_id BIGINT NOT NULL DEFAULT 0,
  content_ids VARCHAR(255) NOT NULL DEFAULT '',
  from_user_id BIGINT NOT NULL DEFAULT 0,
  from_user_real_name VARCHAR(128) NOT NULL DEFAULT '',
  user_id BIGINT NOT NULL DEFAULT 0,
  mark_read_at TIMESTAMP NULL DEFAULT NULL,
  user_real_name VARCHAR(128) DEFAULT '',
  label_ids VARCHAR(512) DEFAULT '',
  audit_status SMALLINT DEFAULT NULL,
  title VARCHAR(128) DEFAULT '',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  retransmission_postscript VARCHAR(512) DEFAULT NULL,
  retransmission_user_id BIGINT DEFAULT NULL,
  retransmission_user_real_name VARCHAR(128) DEFAULT NULL
);

CREATE INDEX idx_infrastructure_push_content_record_push_content_id ON infrastructure_push_content_record (push_content_id);
CREATE INDEX idx_infrastructure_push_content_record_user_id ON infrastructure_push_content_record (user_id);

-- 89. infrastructure_push_content_retweets
CREATE TABLE infrastructure_push_content_retweets (
  id BIGSERIAL PRIMARY KEY,
  push_content_id BIGINT NOT NULL DEFAULT 0,
  from_user_id BIGINT NOT NULL DEFAULT 0,
  user_id BIGINT NOT NULL DEFAULT 0,
  user_real_name VARCHAR(128) NOT NULL DEFAULT '',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT id_93200703897600 UNIQUE (id)
);

CREATE INDEX infrastructure_push_content_retweets_push_content_id ON infrastructure_push_content_retweets (push_content_id);
CREATE INDEX infrastructure_push_content_retweets_from_user_id ON infrastructure_push_content_retweets (from_user_id);

-- 90. infrastructure_push_content_shares
CREATE TABLE infrastructure_push_content_shares (
  id BIGSERIAL PRIMARY KEY,
  push_content_id BIGINT NOT NULL DEFAULT 0,
  from_user_id BIGINT NOT NULL DEFAULT 0,
  user_id BIGINT NOT NULL DEFAULT 0,
  user_real_name VARCHAR(128) NOT NULL DEFAULT '',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  secret_key VARCHAR(256) DEFAULT NULL,
  status SMALLINT DEFAULT 0
);

CREATE INDEX infrastructure_push_content_shares_from_user_id ON infrastructure_push_content_shares (from_user_id);
CREATE INDEX infrastructure_push_content_shares_push_content_id ON infrastructure_push_content_shares (push_content_id);

-- 91. infrastructure_push_content_statistics
CREATE TABLE infrastructure_push_content_statistics (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL DEFAULT 0,
  way SMALLINT NOT NULL DEFAULT 0,
  type SMALLINT NOT NULL DEFAULT 0,
  type_value BIGINT NOT NULL DEFAULT 0,
  statistics INT NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT idx_infrastructure_push_content_statistics_uni_qhdata_stx_00b20a UNIQUE (way, user_id, type, type_value)
);

CREATE INDEX idx_qhdata_stxz_infrastructure_push_content_statistics_user_id ON infrastructure_push_content_statistics (user_id);

-- 92. infrastructure_push_content_sync_log
CREATE TABLE infrastructure_push_content_sync_log (
  id BIGSERIAL PRIMARY KEY,
  channel SMALLINT NOT NULL DEFAULT 0,
  status SMALLINT NOT NULL DEFAULT 0,
  retries SMALLINT NOT NULL DEFAULT 0,
  push_content_id BIGINT NOT NULL DEFAULT 0,
  push_record_id BIGINT NOT NULL DEFAULT 0,
  feedback VARCHAR(512) NOT NULL DEFAULT '',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_infrastructure_push_content_sync_log_push_content_id ON infrastructure_push_content_sync_log (push_content_id);

-- 93. infrastructure_sensitive_word_import_log
CREATE TABLE infrastructure_sensitive_word_import_log (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(100) DEFAULT NULL,
  status BIGINT DEFAULT 0,
  type SMALLINT DEFAULT NULL,
  version INT DEFAULT NULL,
  created_by BIGINT DEFAULT NULL,
  updated_by BIGINT DEFAULT NULL,
  deleted_by BIGINT DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 94. infrastructure_sensitive_word_manage
CREATE TABLE infrastructure_sensitive_word_manage (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(100) DEFAULT NULL,
  status BIGINT DEFAULT 0,
  version INT DEFAULT NULL,
  created_by BIGINT DEFAULT NULL,
  updated_by BIGINT DEFAULT NULL,
  deleted_by BIGINT DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 95. infrastructure_used_collection_folder
CREATE TABLE infrastructure_used_collection_folder (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL DEFAULT 0,
  collection_id BIGINT NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_infrastructure_used_collection_folder_user_id ON infrastructure_used_collection_folder (user_id);

-- 切换模式
SET SCHEMA 'qhdata_stxz_macro_search';

-- 96. template
CREATE TABLE template (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL,
  name VARCHAR(60) NOT NULL,
  period_type SMALLINT NOT NULL,
  index_codes TEXT,
  index_names TEXT,
  area_codes TEXT,
  area_names TEXT,
  start_time VARCHAR(10) DEFAULT NULL,
  end_time VARCHAR(10) DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  query_by SMALLINT DEFAULT NULL,
  area_config TEXT
);

-- 97. upload_record
CREATE TABLE upload_record (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT DEFAULT NULL,
  occur_period VARCHAR(10) DEFAULT NULL,
  period_type VARCHAR(20) DEFAULT NULL,
  data_source VARCHAR(20) DEFAULT NULL,
  data_requirement VARCHAR(20) DEFAULT NULL,
  data_update_time VARCHAR(20) DEFAULT NULL,
  file_name VARCHAR(100) DEFAULT NULL,
  status SMALLINT DEFAULT NULL,
  file_uri TEXT,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  user_name VARCHAR(50) DEFAULT NULL,
  user_roles TEXT
);

-- 切换模式
SET SCHEMA 'qhdata_stxz_report';

-- 98. occur_period_convert
CREATE TABLE occur_period_convert (
  id BIGSERIAL PRIMARY KEY,
  collection_id BIGINT NOT NULL,
  type SMALLINT NOT NULL,
  column_id BIGINT NOT NULL,
  column_name VARCHAR(50) NOT NULL,
  copy_from BIGINT DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  CONSTRAINT id_90772213654300 UNIQUE (id)
);

CREATE INDEX idx_qhdata_stxz_graph_occur_period_convert_collection_id ON occur_period_convert (collection_id);

-- 99. report
CREATE TABLE report (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(45) NOT NULL,
  parent_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  priority BIGINT NOT NULL DEFAULT 0,
  manager_id BIGINT NOT NULL,
  type SMALLINT DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  report_name VARCHAR(50) DEFAULT NULL,
  copy_from BIGINT DEFAULT 0,
  is_publish SMALLINT DEFAULT 0,
  approval_status SMALLINT DEFAULT 0,
  report_content TEXT,
  time_granule SMALLINT DEFAULT NULL,
  specific_time VARCHAR(50) DEFAULT NULL,
  version INT DEFAULT 1,
  is_generate SMALLINT DEFAULT 0,
  dynamic_config TEXT,
  cover_url VARCHAR(200) DEFAULT NULL,
  is_latest SMALLINT DEFAULT 0,
  CONSTRAINT id_90762783649800 UNIQUE (id)
);

CREATE INDEX report_parent_id ON report (parent_id);

-- 100. report_copy_detail
CREATE TABLE report_copy_detail (
  id BIGSERIAL PRIMARY KEY,
  task_id BIGINT DEFAULT NULL,
  resource VARCHAR(50) DEFAULT NULL,
  resource_id BIGINT DEFAULT NULL,
  type VARCHAR(10) DEFAULT NULL,
  name VARCHAR(50) DEFAULT NULL,
  result VARCHAR(255) DEFAULT NULL,
  status SMALLINT DEFAULT NULL,
  remark VARCHAR(255) DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 101. report_copy_task
CREATE TABLE report_copy_task (
  id BIGSERIAL PRIMARY KEY,
  special_id BIGINT DEFAULT NULL,
  node_id BIGINT DEFAULT NULL,
  user_id BIGINT DEFAULT NULL,
  progress SMALLINT DEFAULT NULL,
  remark VARCHAR(50) DEFAULT NULL,
  status SMALLINT DEFAULT 0,
  executor_time BIGINT DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 102. report_dynamic_text_input_config
CREATE TABLE report_dynamic_text_input_config (
  id BIGSERIAL PRIMARY KEY,
  node_id BIGINT DEFAULT NULL,
  special_id BIGINT DEFAULT NULL,
  topic_id BIGINT DEFAULT NULL,
  type SMALLINT DEFAULT NULL,
  group_config TEXT,
  index_config TEXT,
  occur_period_field_id BIGINT DEFAULT NULL,
  occur_period_field VARCHAR(50) DEFAULT NULL,
  time_granule SMALLINT DEFAULT NULL,
  default_time VARCHAR(100) DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  copy_from BIGINT DEFAULT NULL,
  instance_id BIGINT DEFAULT NULL,
  table_id BIGINT DEFAULT NULL
);

-- 103. report_dynamic_text_params
CREATE TABLE report_dynamic_text_params (
  id BIGSERIAL PRIMARY KEY,
  node_id BIGINT DEFAULT NULL,
  special_id BIGINT DEFAULT NULL,
  topic_id BIGINT DEFAULT NULL,
  dynamic_text_id BIGINT DEFAULT NULL,
  name VARCHAR(50) DEFAULT NULL,
  type SMALLINT DEFAULT NULL,
  dimension_type SMALLINT DEFAULT NULL,
  input_config_id BIGINT DEFAULT NULL,
  input_group_config TEXT,
  input_index_config TEXT,
  output_config TEXT,
  occur_period_field_id BIGINT DEFAULT NULL,
  occur_period_field VARCHAR(50) DEFAULT NULL,
  time_granule SMALLINT DEFAULT NULL,
  default_time VARCHAR(100) DEFAULT NULL,
  data TEXT,
  show_data TEXT,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  copy_from BIGINT DEFAULT NULL,
  exception_text VARCHAR(150) DEFAULT NULL,
  hash VARCHAR(20) DEFAULT NULL,
  instance_id BIGINT DEFAULT -1,
  table_id BIGINT DEFAULT 0,
  db_type VARCHAR(50) DEFAULT NULL
);

-- 104. report_dynamic_text_results
CREATE TABLE report_dynamic_text_results (
  id BIGSERIAL PRIMARY KEY,
  status BIGINT DEFAULT NULL,
  text_param_id BIGINT DEFAULT NULL,
  condition_hash VARCHAR(500) DEFAULT NULL,
  data TEXT,
  expired_time TIMESTAMP NULL DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  message VARCHAR(255) DEFAULT NULL,
  period_value VARCHAR(50) DEFAULT NULL,
  dynamic_condition TEXT,
  exec_time INT DEFAULT NULL,
  batch_id BIGINT DEFAULT NULL
);

CREATE INDEX idx_report_dynamic_text_results_text_param_id ON report_dynamic_text_results (text_param_id);
CREATE INDEX idx_report_dynamic_text_results_text_condition_hash_param_id ON report_dynamic_text_results (condition_hash, text_param_id);

-- 105. report_export_detail
CREATE TABLE report_export_detail (
  id BIGSERIAL PRIMARY KEY,
  resource VARCHAR(50) DEFAULT NULL,
  name VARCHAR(50) DEFAULT NULL,
  task_id BIGINT DEFAULT NULL,
  type VARCHAR(10) DEFAULT NULL,
  query_dto TEXT,
  config TEXT,
  data TEXT,
  is_dynamic SMALLINT DEFAULT NULL,
  status SMALLINT DEFAULT NULL,
  file_uri TEXT,
  remark VARCHAR(500) DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  need_pic SMALLINT DEFAULT NULL,
  pic_uri TEXT
);

-- 106. report_export_task
CREATE TABLE report_export_task (
  id BIGSERIAL PRIMARY KEY,
  special_id BIGINT DEFAULT NULL,
  node_id BIGINT DEFAULT NULL,
  user_id BIGINT DEFAULT NULL,
  name VARCHAR(50) DEFAULT NULL,
  host VARCHAR(50) DEFAULT NULL,
  uri TEXT,
  progress SMALLINT DEFAULT NULL,
  remark VARCHAR(500) DEFAULT NULL,
  status SMALLINT DEFAULT 0,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 107. report_history
CREATE TABLE report_history (
  id BIGSERIAL PRIMARY KEY,
  report_id BIGINT NOT NULL,
  name VARCHAR(45) NOT NULL,
  user_id BIGINT NOT NULL,
  priority BIGINT NOT NULL DEFAULT 0,
  manager_id BIGINT NOT NULL,
  report_name VARCHAR(50) DEFAULT NULL,
  report_content TEXT,
  time_granule SMALLINT DEFAULT NULL,
  specific_time VARCHAR(50) DEFAULT NULL,
  copy_from BIGINT DEFAULT 0,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  version INT DEFAULT NULL,
  dynamic_config TEXT,
  cover_url VARCHAR(200) DEFAULT NULL,
  is_latest SMALLINT DEFAULT NULL,
  CONSTRAINT id_90762641904000 UNIQUE (id)
);

CREATE INDEX report_history_version ON report_history (version);
CREATE INDEX report_id ON report_history (report_id);

-- 108. report_node
CREATE TABLE report_node (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(200) NOT NULL,
  special_id BIGINT NOT NULL,
  parent_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  config_json TEXT,
  source_num INT DEFAULT NULL,
  priority INT DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  table_ids VARCHAR(2048) DEFAULT NULL,
  type SMALLINT DEFAULT 1,
  node_icon VARCHAR(255) DEFAULT NULL,
  pc_show SMALLINT DEFAULT NULL,
  mobile_show SMALLINT DEFAULT NULL,
  common_json TEXT,
  page_jumps_type SMALLINT DEFAULT NULL,
  open_way SMALLINT DEFAULT NULL,
  page_jumps_special_id BIGINT DEFAULT NULL,
  page_jumps_menu_id BIGINT DEFAULT NULL,
  page_jumps_url VARCHAR(4000) DEFAULT NULL,
  page_jumps_provider_type VARCHAR(32) DEFAULT NULL
);

CREATE INDEX idx_qhdata_stxz_report_report_node_special_id ON report_node (special_id);

-- 109. report_node_filter
CREATE TABLE report_node_filter (
  id BIGSERIAL PRIMARY KEY,
  node_id BIGINT NOT NULL,
  filter_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_qhdata_stxz_report_report_node_filter_node_id ON report_node_filter (node_id);

-- 110. report_node_log
CREATE TABLE report_node_log (
  id BIGSERIAL PRIMARY KEY,
  type SMALLINT NOT NULL,
  config_json TEXT,
  obj_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_qhdata_stxz_report_report_node_log_obj_id ON report_node_log (obj_id);

-- 111. report_node_record
CREATE TABLE report_node_record (
  id BIGSERIAL PRIMARY KEY,
  node_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  record_json TEXT,
  real_name VARCHAR(255) DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_qhdata_stxz_report_report_node_record_node_id ON report_node_record (node_id);

-- 112. report_node_window
CREATE TABLE report_node_window (
  id BIGSERIAL PRIMARY KEY,
  node_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  config_json TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_qhdata_stxz_report_report_node_window_node_id ON report_node_window (node_id);

-- 113. report_replace_detail
CREATE TABLE report_replace_detail (
  id BIGSERIAL PRIMARY KEY,
  task_id BIGINT NOT NULL,
  resource VARCHAR(50) NOT NULL,
  type VARCHAR(50) NOT NULL,
  name VARCHAR(100) DEFAULT NULL,
  is_finished SMALLINT DEFAULT 0,
  retries SMALLINT DEFAULT 0,
  source_table BIGINT NOT NULL,
  target_table BIGINT NOT NULL,
  target_db BIGINT DEFAULT NULL,
  source_fields TEXT,
  target_fields TEXT,
  status SMALLINT NOT NULL,
  origin TEXT,
  result TEXT,
  config TEXT,
  remark TEXT,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 114. report_replace_task
CREATE TABLE report_replace_task (
  id BIGSERIAL PRIMARY KEY,
  special_id BIGINT DEFAULT NULL,
  node_id BIGINT DEFAULT NULL,
  status SMALLINT DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 115. report_resource
CREATE TABLE report_resource (
  id BIGSERIAL PRIMARY KEY,
  report_id BIGINT DEFAULT NULL,
  resource_id BIGINT DEFAULT NULL,
  resource_data TEXT,
  is_dynamic SMALLINT DEFAULT NULL,
  copy_from BIGINT DEFAULT 0,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  version INT DEFAULT 1,
  resource_type SMALLINT DEFAULT NULL,
  static_data TEXT
);

-- 116. report_resource_history
CREATE TABLE report_resource_history (
  id BIGSERIAL PRIMARY KEY,
  report_id BIGINT DEFAULT NULL,
  resource_id BIGINT DEFAULT NULL,
  resource_data TEXT,
  is_dynamic SMALLINT DEFAULT NULL,
  copy_from BIGINT DEFAULT 0,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  version INT DEFAULT NULL,
  resource_type SMALLINT DEFAULT NULL,
  report_resource_id BIGINT DEFAULT NULL,
  static_data TEXT
);

CREATE INDEX report_resource_history_version ON report_resource_history (version);

-- 117. report_share
CREATE TABLE report_share (
  id BIGSERIAL PRIMARY KEY,
  report_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  parent_id BIGINT NOT NULL DEFAULT 0
);

-- 118. report_special
CREATE TABLE report_special (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  topic_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  status INT NOT NULL DEFAULT 0,
  common_json TEXT,
  cover_url VARCHAR(200) DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  table_type SMALLINT DEFAULT NULL,
  table_id BIGINT DEFAULT NULL,
  special_type SMALLINT DEFAULT 0
);

CREATE INDEX idx_qhdata_stxz_report_report_special_topic_id ON report_special (topic_id);

-- 119. report_special_audit
CREATE TABLE report_special_audit (
  id BIGSERIAL PRIMARY KEY,
  special_id DECIMAL(20,0) NOT NULL,
  user_id DECIMAL(20,0) NOT NULL,
  type INT NOT NULL DEFAULT 0,
  comments VARCHAR(200) NOT NULL,
  priority SMALLINT DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_qhdata_stxz_report_report_special_audit_special_id ON report_special_audit (special_id);

-- 120. report_topic
CREATE TABLE report_topic (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(45) NOT NULL,
  parent_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  priority BIGINT NOT NULL DEFAULT 0,
  manger_id BIGINT NOT NULL,
  type SMALLINT DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_qhdata_stxz_report_report_topic_parent_id ON report_topic (parent_id);

-- 121. report_topic_share
CREATE TABLE report_topic_share (
  id BIGSERIAL PRIMARY KEY,
  topic_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  parent_id BIGINT NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 122. report_window_filter
CREATE TABLE report_window_filter (
  id BIGSERIAL PRIMARY KEY,
  window_id BIGINT NOT NULL,
  filter_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 123. resource_refers
CREATE TABLE resource_refers (
  id BIGSERIAL PRIMARY KEY,
  node_id BIGINT NOT NULL,
  special_id BIGINT NOT NULL,
  window_id BIGINT NOT NULL DEFAULT 0,
  resource VARCHAR(50) NOT NULL,
  type SMALLINT NOT NULL,
  resource_id BIGINT NOT NULL,
  parent_id BIGINT DEFAULT NULL,
  config VARCHAR(500) DEFAULT NULL,
  version BIGINT DEFAULT NULL,
  table_ids VARCHAR(255) DEFAULT NULL,
  module SMALLINT NOT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 切换模式
SET SCHEMA 'qhdata_stxz_text_report';

-- 124. auto_report
CREATE TABLE auto_report (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(256) NOT NULL,
  parent_id BIGINT NOT NULL DEFAULT 0,
  occur_period VARCHAR(20) DEFAULT NULL,
  time_format_v2 VARCHAR(50) DEFAULT NULL,
  template_id BIGINT NOT NULL,
  template_version BIGINT DEFAULT NULL,
  publish_at TIMESTAMP NULL DEFAULT NULL,
  user_id BIGINT NOT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  type SMALLINT DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  display_content_enum SMALLINT DEFAULT NULL,
  occur_period_formatted VARCHAR(32) DEFAULT NULL,
  report_uri VARCHAR(256) DEFAULT NULL
);

-- 125. auto_template
CREATE TABLE auto_template (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(256) DEFAULT NULL,
  user_id BIGINT DEFAULT NULL,
  parent_id BIGINT DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  type SMALLINT DEFAULT NULL,
  priority BIGINT DEFAULT 0,
  version BIGINT DEFAULT 0
);

-- 126. auto_template_extra
CREATE TABLE auto_template_extra (
  id BIGSERIAL PRIMARY KEY,
  template_id BIGINT NOT NULL,
  version BIGINT NOT NULL,
  html TEXT,
  resource_map TEXT,
  status SMALLINT NOT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 127. auto_template_global_resource
CREATE TABLE auto_template_global_resource (
  id BIGSERIAL PRIMARY KEY,
  template_id BIGINT DEFAULT NULL,
  version BIGINT DEFAULT NULL,
  resource BIGINT DEFAULT NULL,
  resource_type SMALLINT DEFAULT NULL,
  config TEXT,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  value TEXT
);

-- 128. auto_template_resource
CREATE TABLE auto_template_resource (
  id BIGSERIAL PRIMARY KEY,
  template_id BIGINT NOT NULL,
  version BIGINT NOT NULL,
  resource BIGINT NOT NULL,
  config TEXT,
  resource_type SMALLINT DEFAULT NULL,
  module SMALLINT DEFAULT NULL,
  relation_id BIGINT DEFAULT NULL,
  relation_parent BIGINT DEFAULT NULL,
  table_id BIGINT DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

-- 129. data_option
CREATE TABLE data_option (
  id BIGSERIAL PRIMARY KEY,
  config TEXT,
  user_id BIGINT NOT NULL,
  source SMALLINT DEFAULT NULL,
  source_id BIGINT DEFAULT NULL,
  static_text TEXT,
  time_granule SMALLINT DEFAULT NULL,
  option_date TEXT,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  sub_source_id BIGINT DEFAULT NULL,
  extra VARCHAR(255) DEFAULT NULL
);

CREATE INDEX idx_qhdata_stxz_text_report_data_option_source ON data_option (source);
CREATE INDEX idx_qhdata_stxz_text_report_data_option_source_id ON data_option (source_id);
CREATE INDEX idx_qhdata_stxz_text_report_data_option_sub_source_id ON data_option (sub_source_id);

-- 130. dynamic_resource
CREATE TABLE dynamic_resource (
  id BIGSERIAL PRIMARY KEY,
  resource_id BIGINT NOT NULL,
  dynamic_condition TEXT,
  condition_hash VARCHAR(255) DEFAULT NULL,
  static_text TEXT,
  status SMALLINT DEFAULT NULL,
  expired_time TIMESTAMP NULL DEFAULT NULL,
  time_granule SMALLINT DEFAULT NULL,
  option_date TEXT,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_qhdata_stxz_text_report_dynamic_resource_resource_id ON dynamic_resource (resource_id);

-- 131. report
CREATE TABLE report (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(45) NOT NULL,
  parent_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  priority BIGINT NOT NULL DEFAULT 0,
  manager_id BIGINT NOT NULL,
  type SMALLINT DEFAULT NULL,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  report_name VARCHAR(50) DEFAULT NULL,
  copy_from BIGINT DEFAULT 0,
  is_publish SMALLINT DEFAULT 0,
  approval_status SMALLINT DEFAULT 0,
  report_content TEXT,
  time_granule SMALLINT DEFAULT NULL,
  specific_time VARCHAR(50) DEFAULT NULL,
  version INT DEFAULT 1,
  is_generate SMALLINT DEFAULT 0,
  dynamic_config TEXT,
  cover_url VARCHAR(200) DEFAULT NULL,
  is_latest SMALLINT DEFAULT 0
);

CREATE INDEX idx_qhdata_stxz_text_report_report_parent_id ON report (parent_id);

-- 132. report_history
CREATE TABLE report_history (
  id BIGSERIAL PRIMARY KEY,
  report_id BIGINT NOT NULL,
  name VARCHAR(45) NOT NULL,
  user_id BIGINT NOT NULL,
  priority BIGINT NOT NULL DEFAULT 0,
  manager_id BIGINT NOT NULL,
  report_name VARCHAR(50) DEFAULT NULL,
  report_content TEXT,
  time_granule SMALLINT DEFAULT NULL,
  specific_time VARCHAR(50) DEFAULT NULL,
  copy_from BIGINT DEFAULT 0,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  version INT DEFAULT NULL,
  dynamic_config TEXT,
  cover_url VARCHAR(200) DEFAULT NULL,
  is_latest SMALLINT DEFAULT NULL
);

CREATE INDEX idx_qhdata_stxz_text_report_report_history_report_id ON report_history (report_id);
CREATE INDEX idx_qhdata_stxz_text_report_report_history_version ON report_history (version);

-- 133. report_resource
CREATE TABLE report_resource (
  id BIGSERIAL PRIMARY KEY,
  report_id BIGINT DEFAULT NULL,
  resource_id BIGINT DEFAULT NULL,
  resource_data TEXT,
  is_dynamic SMALLINT DEFAULT NULL,
  copy_from BIGINT DEFAULT 0,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  version INT DEFAULT 1,
  resource_type SMALLINT DEFAULT NULL,
  static_data TEXT
);

CREATE INDEX idx_qhdata_stxz_text_report_report_resource_report_id ON report_resource (report_id);
CREATE INDEX idx_qhdata_stxz_text_report_report_resource_resource_id ON report_resource (resource_id);

-- 134. report_resource_history
CREATE TABLE report_resource_history (
  id BIGSERIAL PRIMARY KEY,
  report_id BIGINT DEFAULT NULL,
  resource_id BIGINT DEFAULT NULL,
  resource_data TEXT,
  is_dynamic SMALLINT DEFAULT NULL,
  copy_from BIGINT DEFAULT 0,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  version INT DEFAULT NULL,
  resource_type SMALLINT DEFAULT NULL,
  report_resource_id BIGINT DEFAULT NULL,
  static_data TEXT
);

CREATE INDEX idx_qhdata_stxz_text_report_report_resource_history_version ON report_resource_history (version);
CREATE INDEX idx_qhdata_stxz_text_report_report_resource_history_report_id ON report_resource_history (report_id);
CREATE INDEX idx_report_resource_history_idx_qhdata_stxz_text_report_r_57c3b0 ON report_resource_history (report_resource_id);

-- 135. report_share
CREATE TABLE report_share (
  id BIGSERIAL PRIMARY KEY,
  report_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  parent_id BIGINT NOT NULL DEFAULT 0
);

CREATE INDEX idx_qhdata_stxz_text_report_report_share_parent_id ON report_share (parent_id);
CREATE INDEX idx_qhdata_stxz_text_report_report_share_report_id ON report_share (report_id);