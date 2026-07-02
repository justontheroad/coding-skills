package cn.qhdata.stxz.infrastructure.content.domain.collection.entity;

import cn.qhdata.stxz.common.domain.base.DataEntity;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;
import lombok.EqualsAndHashCode;

import javax.validation.constraints.NotNull;

/**
 * 内容收藏标签关联
 */
@EqualsAndHashCode(callSuper = true)
@Data
@TableName(value = "infrastructure_collection_label_relation")
public class CollectionLabelRelation extends DataEntity {
    /**
     * 收藏id
     */
    @NotNull(message = "收藏id必填")
    private Long collectionId;

    /**
     * 收藏标签id
     */
    @NotNull(message = "收藏标签id必填")
    private Long labelId;
}
