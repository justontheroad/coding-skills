package cn.qhdata.stxz.infrastructure.content.domain.collection.repository;

import cn.hutool.core.collection.CollUtil;
import cn.qhdata.stxz.common.domain.base.BaseRepository;
import cn.qhdata.stxz.infrastructure.content.domain.collection.entity.CollectionLabel;
import cn.qhdata.stxz.infrastructure.content.domain.collection.mapper.CollectionLabelMapper;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public class CollectionLabelRepository extends BaseRepository<CollectionLabel, CollectionLabelMapper> {
    public List<CollectionLabel> selectListByUserId(Long userId, List<Long> ids) {
        LambdaQueryWrapper<CollectionLabel> queryWrapper = queryWrapper();
        queryWrapper.in(!CollUtil.isEmpty(ids), CollectionLabel::getId, ids);
        queryWrapper.eq(CollectionLabel::getUserId, userId);
        // queryWrapper.orderByDesc(CollectionLabel::getId);
        return mapper.selectList(queryWrapper);
    }

    public CollectionLabel selectByNameAndUserId(String name, Long userId) {
        LambdaQueryWrapper<CollectionLabel> queryWrapper = queryWrapper();
        queryWrapper.eq(null != name && !name.isEmpty(), CollectionLabel::getLabelName, name);
        queryWrapper.eq(CollectionLabel::getUserId, userId);
        queryWrapper.orderByDesc(CollectionLabel::getId);
        List<CollectionLabel> list = mapper.selectList(queryWrapper);
        return 0 < list.size() ? list.get(0) : null;
    }
}
