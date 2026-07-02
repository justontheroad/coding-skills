package cn.qhdata.stxz.infrastructure.content.domain.collection.repository;

import cn.qhdata.stxz.common.domain.base.BaseRepository;
import cn.qhdata.stxz.infrastructure.content.domain.collection.entity.CollectionLabelRelation;
import cn.qhdata.stxz.infrastructure.content.domain.collection.mapper.CollectionLabelRelationMapper;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public class CollectionLabelRelationRepository extends BaseRepository<CollectionLabelRelation, CollectionLabelRelationMapper> {
    public List<CollectionLabelRelation> selectByCollectionId(Long collectionId) {
        LambdaQueryWrapper<CollectionLabelRelation> query = queryWrapper();
        query.eq(CollectionLabelRelation::getCollectionId, collectionId);
        query.orderByDesc(CollectionLabelRelation::getId);
        return mapper.selectList(query);
    }
    public List<CollectionLabelRelation> selectAll() {
        LambdaQueryWrapper<CollectionLabelRelation> query = queryWrapper();
        return mapper.selectList(query);
    }
}
