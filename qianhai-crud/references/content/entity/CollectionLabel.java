package cn.qhdata.stxz.infrastructure.content.domain.collection.entity;

import cn.qhdata.stxz.common.domain.base.DataEntity;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;
import lombok.EqualsAndHashCode;
import org.hibernate.validator.constraints.Length;

import javax.validation.constraints.NotBlank;

/**
 * 内容收藏标签
 */
@EqualsAndHashCode(callSuper = true)
@Data
@TableName(value = "infrastructure_collection_label")
public class CollectionLabel extends DataEntity {
    /**
     * 用户id
     */
    // @NotNull(message = "用户id必填")
    private Long userId;

    /**
     * 标签名称
     */
    @NotBlank(message = "标签名称必填")
    @Length(min = 1, max = 10, message = "标签名称长度必须在1到10位之间")
    private String labelName;
}
