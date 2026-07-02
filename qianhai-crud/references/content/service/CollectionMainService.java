package cn.qhdata.stxz.infrastructure.content.domain.collection.service;

import cn.hutool.core.bean.BeanUtil;
import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.collection.ListUtil;
import cn.hutool.core.lang.tree.Tree;
import cn.hutool.core.lang.tree.TreeNodeConfig;
import cn.hutool.core.lang.tree.TreeUtil;
import cn.hutool.core.map.MapUtil;
import cn.hutool.core.util.ObjectUtil;
import cn.hutool.core.util.StrUtil;
import cn.qhdata.stxz.common.web.components.page.TableDataInfo;
import cn.qhdata.stxz.common.web.components.page.TableSupport;
import cn.qhdata.stxz.common.domain.exception.BusinessException;
import cn.qhdata.stxz.common.domain.exception.BusinessNoAlertException;
import cn.qhdata.stxz.common.remote.infrastructure.file.dto.RemoteFileDTO;
import cn.qhdata.stxz.common.user.dto.UserInfo;
import cn.qhdata.stxz.common.user.infrastructure.remote.RemoteUserService;
import cn.qhdata.stxz.common.web.utils.PageUtils;
import cn.qhdata.stxz.infrastructure.content.application.dto.ContentSimpleDTO;
import cn.qhdata.stxz.infrastructure.content.application.dto.LabelSimpleDTO;
import cn.qhdata.stxz.infrastructure.content.domain.collection.dto.*;
import cn.qhdata.stxz.infrastructure.content.domain.collection.entity.Collection;
import cn.qhdata.stxz.infrastructure.content.domain.collection.entity.CollectionLabel;
import cn.qhdata.stxz.infrastructure.content.domain.collection.entity.CollectionLabelRelation;
import cn.qhdata.stxz.infrastructure.content.domain.content.dto.ContentDTO;
import cn.qhdata.stxz.infrastructure.content.domain.content.entity.Content;
import cn.qhdata.stxz.infrastructure.content.domain.content.service.ContentMainService;
import cn.qhdata.stxz.infrastructure.content.domain.content.service.ContentService;
import cn.qhdata.stxz.infrastructure.content.domain.push.entity.PushContent;
import cn.qhdata.stxz.infrastructure.content.domain.push.service.PushContentService;
import cn.qhdata.stxz.infrastructure.content.infrastructure.components.ContentHelper;
import cn.qhdata.stxz.infrastructure.content.infrastructure.configurations.CollectionConfiguration;
import cn.qhdata.stxz.infrastructure.content.infrastructure.constants.ContentConstants;
import cn.qhdata.stxz.infrastructure.content.infrastructure.enums.ContentTypeEnum;
import cn.qhdata.stxz.infrastructure.content.infrastructure.remote.FileService;
import com.github.pagehelper.PageInfo;
import lombok.AllArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.apache.commons.lang3.StringUtils;
import org.springframework.stereotype.Service;

import java.util.*;
import java.util.function.Function;
import java.util.stream.Collectors;

/**
 * 收藏主服务
 */
@Slf4j
@AllArgsConstructor
@Service
public class CollectionMainService {
    private CollectionService collectionService;

    private CollectionLabelService collectionLabelService;

    private CollectionLabelRelationService collectionLabelRelationService;

    private CollectionConfiguration collectionConfiguration;

    private PushContentService pushContentService;

    private ContentService contentService;

    private ContentMainService contentMainService;

    private RemoteUserService userService;

    private FileService fileService;

    /**
     * 删除文件夹/收藏
     *
     * @param dto 公共删除dto
     * @return 受影响的行数
     */
    public Integer delete(CommonRemoveForUserDTO dto) {
        String failed = "删除失败";
        // 查询信息
        Collection collection = collectionService.collectionInfo(dto.getId());
        if (null == collection) {
            return 1; // 已删除的数据，返回成功
        } else if (!collection.getUserId().equals(dto.getUserId()) || collection.getId().equals(CollectionService.ROOT_COLLECTION_ID)) {
            throw new BusinessException(failed);
        }

        List<Collection> remCollections = ListUtil.toList(collection);
        // 如果是文件夹类型，查找所有子集，通过chain检索 —— 调整逻辑，存在子集时不允许删除
        if (ContentTypeEnum.FOLDER.getType().equals(collection.getType())) {
            CollectionUserQuery query = new CollectionUserQuery();
            query.setUserId(dto.getUserId());
            query.setParentId(dto.getId());
            if (hasChildren(query)) {
                throw new BusinessNoAlertException("当前文件夹下有资源无法删除");
            }
        }
        // 删除收藏
        List<Long> collectionIds = remCollections.stream().map(Collection::getId).collect(Collectors.toList());
        Integer result = collectionService.batchDeleteById(collectionIds);
        if (0 >= result.compareTo(0)) {
            throw new BusinessException(failed);
        }
        // 推送类型，不能删除对应内容
        if (0 < collection.getPushContentId().compareTo(0L)) {
            return result;
        }
        // 非推送类型的数据，才需要同步内容删除
        // List<String> contentIds = remCollections.stream().map(Collection::getContentIds).filter(ids -> !ids.isEmpty()).collect(Collectors.toList());
        List<String> contentIds = remCollections.stream().map(Collection::getContentIds).filter(StringUtils::isNotBlank).collect(Collectors.toList());
        if (!CollUtil.isEmpty(contentIds)) {
            List<Long> contentIdList = ContentHelper.batchSplitContentIds(contentIds, true);
            if (0 >= contentService.batchDeleteByIdAndUser(dto.getUserId(), contentIdList).compareTo(0)) {
                throw new BusinessException(failed);
            }
        }

        return result;
    }

    /**
     * 使用推送id删除收藏
     *
     * @param dto 公共删除dto
     * @return 受影响的行数
     */
    public Integer deleteFromPush(CommonRemoveForUserDTO dto) {
        // 使用推送id查询唯一的收藏 —— 可能存在多行数据，只处理第一行
        CollectionUserQuery query = new CollectionUserQuery();
        query.setUserId(dto.getUserId());
        query.setPushContentId(dto.getId());
        List<Collection> collectionList = collectionService.searchCollectionsForUser(query);
        if (CollUtil.isEmpty(collectionList)) {
            throw new BusinessException("删除失败");
        }

        dto.setId(collectionList.get(0).getId()); // 替换为收藏id
        return delete(dto);
    }

    /**
     * 获取文件夹树
     *
     * @param query 收藏查询
     * @return 文件夹列表
     */
    public List<Tree<Long>> getFolderTree(CollectionQuery query) {
        List<FolderOfCollection> lists = collectionService.getFolderForUser(query.getUserId());
        return list2Tree(lists, -1L);
    }

    /**
     * 获取收藏树
     *
     * @param query 查询
     * @return 收藏夹
     */
    public List<Tree<Long>> getCollectionTree(CollectionUserQuery query) {
        // 默认优先级排序
        if (ObjectUtil.isNull(query.getPrioritySort())) {
            query.setPrioritySort(true);
        }
        List<FolderOfCollection> lists = collectionService.getCollectionsForUser(query);
        return list2Tree(lists, -1L);
    }

    /**
     * 获取收藏子集
     *
     * @param query 查询
     * @return 收藏分页表
     */
    public TableDataInfo getCollectionChildren(CollectionUserQuery query) {
        if (ObjectUtil.isNull(query.getParentId()) || 0 > query.getParentId()) {
            throw new BusinessException("父亲id异常");
        }
        // 默认不查询收藏夹
        if (ObjectUtil.isNull(query.getFilterFolder())) {
            query.setFilterFolder(true);
        }
        // 默认优先级排序
        if (ObjectUtil.isNull(query.getPrioritySort())) {
            query.setPrioritySort(true);
        }
        // 处理类型
        if (!CollUtil.isEmpty(query.getTypes())) {
            List<Integer> typeList = CollUtil.newArrayList();
            for (String type : query.getTypes()) {
                typeList.addAll(Arrays.stream(type.split(",")).map(Integer::parseInt).collect(Collectors.toList()));
            }
            query.setTypeList(typeList);
        }

        List<Collection> list = collectionService.searchCollectionsForUser(query);
        List<CollectionDTO> results = decorateCollection(list, true);
        return TableSupport.initTableDataInfo(list, results);
    }

    /**
     * 是否有子集
     *
     * @param query 查询
     * @return 是否有子集
     */
    public boolean hasChildren(CollectionUserQuery query) {
        PageUtils.startPage(1, 1, false);
        return collectionService.hasChildren(query);
    }

    /**
     * 收藏子集的查询条件
     *
     * @param query 查询
     * @return 条件
     */
    public Map<String, Object> conditionForCollectionChildren(CollectionUserQuery query) {
        if (null == query.getParentId()) {
            query.setParentId(0L);
        }
        // 从收藏中获取 类型、标签、推送人id
        // 类型需要转为文本，图表快照和动态图表需要合并为图表
        List<Integer> typeList = collectionService.typeGroup(query.getUserId(), query.getParentId());
        Map<String, CollectionType> typeMap = MapUtil.newHashMap();
        typeList.forEach(type -> {
            // 过滤文件夹类型
            if (ContentTypeEnum.FOLDER.getType().equals(type)) {
                return;
            }
            CollectionType collectionType = new CollectionType();
            collectionType.setType(type.toString());
            collectionType.setTypeShow(ContentTypeEnum.getTextByType(type));
            typeMap.put(type.toString(), collectionType);
        });
        // 当存在图表快照或动态图表时，替换为图表
        if (typeMap.containsKey(ContentTypeEnum.CHART_SNAPSHOT.getType().toString()) || typeMap.containsKey(ContentTypeEnum.CHART_DYNAMIC.getType().toString())) {
            String tmpType = StrUtil.join(",", ContentTypeEnum.splitChart());
            CollectionType collectionType = new CollectionType();
            collectionType.setType(tmpType);
            collectionType.setTypeShow(ContentTypeEnum.getTextByType(ContentTypeEnum.CHART.getType()));
            typeMap.put(tmpType, collectionType);
            typeMap.remove(ContentTypeEnum.CHART_SNAPSHOT.getType().toString());
            typeMap.remove(ContentTypeEnum.CHART_DYNAMIC.getType().toString());
        }
        // map to list
        List<CollectionType> types = ListUtil.list(false);
        for (Map.Entry<String, CollectionType> entry : typeMap.entrySet()) {
            types.add(entry.getValue());
        }
        // 查询标签
        List<Long> labelIds = collectionService.labelGroupSortedByUsage(query.getUserId(), query.getParentId());
        List<CollectionLabel> labels = ListUtil.list(false);
        if (!CollUtil.isEmpty(labelIds)) {
            labels = collectionLabelService.getListByIds(labelIds);
        }
        // 查询创建人
        Map<String, Long> fromUserMap = collectionService.fromUserGroup(query.getUserId(), query.getParentId());
        List<CollectionUser> fromUsers = ListUtil.list(false);
        fromUserMap.forEach((userRealName, userId) -> {
            CollectionUser collectionUser = new CollectionUser();
            collectionUser.setUserId(userId);
            collectionUser.setUserRealName(userRealName);
            collectionUser.setUserHeads("");
            collectionUser.setDepartmentName("");
            fromUsers.add(collectionUser);
        });

        Map<String, Object> conditionMapping = new HashMap<>();
        conditionMapping.put("type", types);
        conditionMapping.put("label", labels);
        conditionMapping.put("createUser", fromUsers);
        return conditionMapping;
    }

    /**
     * 搜索收藏
     *
     * @param query 查询
     * @return 收藏DTO列表
     */
    public List<CollectionDTO> searchCollections(CollectionUserQuery query) {
        // 默认不查询收藏夹
        if (ObjectUtil.isNull(query.getFilterFolder())) {
            query.setFilterFolder(true);
        }
        List<Collection> list = collectionService.searchCollectionsForUser(query);
        return decorateCollection(list, false);
    }

    /**
     * 搜索收藏
     *
     * @param query 查询
     * @return 收藏DTO列表
     */
    public TableDataInfo searchCollectionsWithPaging(CollectionUserQuery query) {
        // 默认不查询收藏夹
        if (ObjectUtil.isNull(query.getFilterFolder())) {
            query.setFilterFolder(true);
        }
        List<Collection> list = collectionService.searchCollectionsForUser(query);
        List<CollectionDTO> results = decorateCollection(list, false);

        TableDataInfo rspData = new TableDataInfo();
        rspData.setRows(results);
        rspData.setTotal(new PageInfo<>(list).getTotal());
        return rspData;
    }

    /**
     * 添加收藏
     *
     * @param dto 收藏dto
     * @return 自增id
     */
    public Long addCollection(CollectionEditDTO dto) {
        String failed = "添加收藏失败";
        // 获取有效的标签id，校验标签合法性
        List<Long> labelIds = ContentHelper.splitLabelIds(dto.getLabelIds());
        List<CollectionLabel> collectionLabels = collectionLabelService.getListByUserId(dto.getUserId(), labelIds);
        List<Long> existLabelIds = collectionLabels.stream().map(CollectionLabel::getId).collect(Collectors.toList());
        if (!existLabelIds.containsAll(labelIds)) {
            log.error("{}，标签数据异常", failed);
            throw new BusinessException(failed);
        }
        // 检测推送内容有效性
        PushContent pushContent = null;
        if (null != dto.getPushContentId() && 0 < dto.getPushContentId().compareTo(0L)) {
            pushContent = pushContentService.checkPushContent(dto.getPushContentId());
        }
        // 推送内容id为0时，创建人为自己；推送内容id非0时，创建人为推送的创建人
        // 添加内容
        if (null != pushContent) {
            // 检查推送是否被收藏
            Map<Long, Boolean> hasBeenCollection = pushContentsHasBeenCollection(Collections.singletonList(pushContent.getId()), dto.getUserId());
            if (hasBeenCollection.containsKey(pushContent.getId()) && hasBeenCollection.get(pushContent.getId())) {
                throw new BusinessException(failed + "，推送已被收藏过！");
            }

            // 复用推送内容
            dto.setContentGroupId(pushContent.getContentGroupId());
            dto.setContentIds(pushContent.getContentIds());
            dto.setRelationId(pushContent.getRelationId());
            dto.setIsDynamicData(pushContent.getIsDynamicData());
            dto.setFromUserId(pushContent.getUserId());
            dto.setFromUserRealName(pushContent.getUserRealName());
        } else {
            Long contentGroupId = contentMainService.getContentGroupId();
            dto.setContentGroupId(contentGroupId);
            ContentDTO contentDTO = BeanUtil.toBean(dto, ContentDTO.class);
            contentDTO.setResourceType(ContentConstants.RESOURCE_TYPE_IS_CONTENT_COLLECTION); // 资源类型为收藏
            Long contentId = contentMainService.addContent(contentDTO);
            if (0 >= contentId.compareTo(0L)) {
                log.error("{}，添加内容失败", failed);
                throw new BusinessException(failed);
            }
            dto.setContentIds(contentId.toString()); // 补充内容id
            dto.setFromUserId(dto.getUserId());
            dto.setFromUserRealName(dto.getUserRealName());
        }
        // 添加收藏
        Long collectionId = collectionService.add(dto);
        if (0 >= collectionId.compareTo(0L)) {
            log.error(failed);
            throw new BusinessException(failed);
        }
        // 添加标签关联
        if (null != dto.getLabelIds() && !dto.getLabelIds().isEmpty()) {
            if (0 >= collectionLabelRelationService.saveLabelRelation(collectionId, labelIds).compareTo(0)) {
                log.error("添加收藏失败，添加收藏标签关联失败");
                throw new BusinessException(failed);
            }
        }

        return collectionId;
    }

    /**
     * 推送添加到收藏
     *
     * @param collectionFromPushDTO 推送添加到收藏dto
     * @return 自增id
     */
    public Long addCollectionFromPush(CollectionFromPushDTO collectionFromPushDTO) {
        // 检测推送内容有效性
        PushContent pushContent = pushContentService.checkPushContent(collectionFromPushDTO.getPushContentId());
        // 复用推送内容
        CollectionEditDTO dto = BeanUtil.toBean(collectionFromPushDTO, CollectionEditDTO.class);
        // 补充收藏必要信息
        dto.setModule(pushContent.getModule());
        dto.setType(pushContent.getType());
        dto.setRelationId(pushContent.getRelationId());
        dto.setCover(pushContent.getCover());

        return addCollection(dto);
    }

    /**
     * 修改收藏名称
     *
     * @param dto 收藏名称修改dto
     * @return 受影响的行数
     */
    public Integer modifyCollectionName(CollectionNameEditDTO dto) {
        Collection collection = collectionService.collectionInfo(dto.getId());
        if (null == collection || !collection.getUserId().equals(dto.getUserId())) {
            throw new BusinessException("名称修改失败");
        }

        if (collection.getType().equals(ContentTypeEnum.FOLDER.getType())) {
            return collectionService.modifyFolderName(dto);
        }
        return collectionService.modifyCollectionName(dto);
    }

    /**
     * 移动文件夹/收藏
     *
     * @param dto 收藏移动dto
     * @return 受影响的行数
     */
    public Integer moveCollection(CollectionMoveDTO dto) {
        Collection collection = collectionService.collectionInfo(dto.getId());
        if (null == collection
                || !collection.getUserId().equals(dto.getUserId())
                || collection.getId().equals(CollectionService.ROOT_COLLECTION_ID)
        ) {
            throw new BusinessException("移动失败");
        }

        if (collection.getType().equals(ContentTypeEnum.FOLDER.getType())) {
            return collectionService.moveFolder(dto);
        }

        return collectionService.moveCollection(dto);
    }

    /**
     * 移动文件夹
     *
     * @param dto 收藏移动dto
     * @return 受影响的行数
     */
    public Integer moveFolder(CollectionMoveDTO dto) {
        checkMoveFolder(dto.getId(), dto.getUserId());
        return collectionService.moveFolder(dto);
    }

    /**
     * 移动文件夹-第二版
     *
     * @param dto 收藏移动dto
     * @return 受影响的行数
     */
    public Integer moveFolder(CollectionMoveV2DTO dto) {
        checkMoveFolder(dto.getId(), dto.getUserId());
        return collectionService.moveFolder(dto);
    }

    /**
     * 检查移动
     * @param id id
     * @param userId 用户id
     * @throws BusinessException 移动文件夹失败
     */
    private void checkMoveFolder(Long id, Long userId) {
        Collection collection = collectionService.collectionInfo(id);
        if (null == collection
                || !collection.getUserId().equals(userId)
                || collection.getId().equals(CollectionService.ROOT_COLLECTION_ID)
                || !collection.getType().equals(ContentTypeEnum.FOLDER.getType())
        ) {
            throw new BusinessException(CollectionService.MOVE_FOLDER_FAILED);
        }
    }

    /**
     * 移动到文件夹
     *
     * @param dto 收藏移动dto
     * @return 受影响的行数
     */
    public Integer collectionMoveToFolder(CollectionMoveDTO dto) {
        Collection collection = collectionService.collectionInfo(dto.getId());
        if (null == collection
                || !collection.getUserId().equals(dto.getUserId())
                || collection.getId().equals(CollectionService.ROOT_COLLECTION_ID)
                || collection.getType().equals(ContentTypeEnum.FOLDER.getType())
        ) {
            throw new BusinessException("收藏移动失败");
        }

        return collectionService.moveCollection(dto);
    }

    /**
     * 推送内容已经被收藏
     *
     * @param pushContentIds 推送内容id列表
     * @param userId         用户id
     * @return 推送内容id与被收藏状态
     */
    public Map<Long, Boolean> pushContentsHasBeenCollection(List<Long> pushContentIds, Long userId) {
        if (CollUtil.isEmpty(pushContentIds)) {
            return MapUtil.newHashMap();
        }
        // 查询推送内容是否存在
        List<Long> availabilityOfPushContent = collectionService.existsPushContentByUserId(pushContentIds, userId);
        Map<Long, Boolean> result = MapUtil.newHashMap(pushContentIds.size());
        pushContentIds.forEach(contentId -> result.put(contentId, availabilityOfPushContent.contains(contentId)));
        return result;
    }

    /**
     * 装饰收藏
     *
     * @param list          收藏列表
     * @param simpleContent 简易内容
     * @return 收藏DTO列表
     */
    private List<CollectionDTO> decorateCollection(List<Collection> list, Boolean simpleContent) {
        if (CollUtil.isEmpty(list)) {
            return ListUtil.empty();
        }

        List<CollectionDTO> results = BeanUtil.copyToList(list, CollectionDTO.class);
        // 查询内容
        List<String> contentIds = results.stream().map(CollectionDTO::getContentIds).collect(Collectors.toList());
        Map<Long, Content> contentMap = MapUtil.newHashMap(contentIds.size());
        if (!CollUtil.isEmpty(contentIds)) {
            List<Long> contentIdList = ContentHelper.batchSplitContentIds(contentIds, true);
            List<Content> contents = !simpleContent ? contentService.getListByIds(contentIdList) : contentService.getSimpleListByIds(contentIdList);
            if (!CollUtil.isEmpty(contents)) {
                contentMap = contents.stream().collect(Collectors.toMap(Content::getId, Function.identity(), (key1, key2) -> key2));
            }
        }
        // 查询标签
        List<String> labelIdsList = results.stream().map(Collection::getLabelIds).collect(Collectors.toList());
        Map<Long, CollectionLabel> labelMap = MapUtil.newHashMap(labelIdsList.size());
        if (!CollUtil.isEmpty(labelIdsList)) {
            List<Long> labelIdList = ContentHelper.batchSplitLabelIds(labelIdsList, true);
            List<CollectionLabel> labels = collectionLabelService.getListByIds(labelIdList);
            if (!CollUtil.isEmpty(labels)) {
                labelMap = labels.stream().collect(Collectors.toMap(CollectionLabel::getId, Function.identity(), (key1, key2) -> key2));
            }
        }
        // 查询用户信息
        List<Long> userIdList = results.stream().map(Collection::getUserId).collect(Collectors.toList());
        Map<Long, UserInfo> userMap = MapUtil.newHashMap(userIdList.size());
        if (!CollUtil.isEmpty(userIdList)) {
            List<UserInfo> userInfoList = userService.listByIds(userIdList);
            if (!CollUtil.isEmpty(userInfoList)) {
                userMap = userInfoList.stream().collect(Collectors.toMap(UserInfo::getUserId, Function.identity(), (key1, key2) -> key2));
            }
        }
        // 查询收藏封面绝对url
        List<String> coverList = results.stream().map(Collection::getCover).collect(Collectors.toList());
        Map<String, String> coverMap = MapUtil.newHashMap(coverList.size());
        if (!CollUtil.isEmpty(coverList)) {
            List<RemoteFileDTO> coverAbsoluteUrls = fileService.batchGetAbsoluteUrl(coverList);
            log.info("封面{}，封面url{}", coverList, coverAbsoluteUrls);
            if (!CollUtil.isEmpty(coverAbsoluteUrls)) {
                coverMap = coverAbsoluteUrls.stream().collect(Collectors.toMap(RemoteFileDTO::getRelativePath, RemoteFileDTO::getAbsolutePath, (key1, key2) -> key2));
            }
        }

        for (CollectionDTO result : results) {
            result.setTypeShow(ContentTypeEnum.getTextByType(result.getType()));
            // 内容
            List<ContentSimpleDTO> contents = ListUtil.list(false);
            // 匹配使用次数
            int usageTime = 0;
            if (StrUtil.isNotEmpty(result.getContentIds())) {
                for (Long contentId : ContentHelper.splitContentIds(result.getContentIds())) {
                    Content tmpContent = contentMap.get(contentId);
                    if (ObjectUtil.isNull(tmpContent)) {
                        continue;
                    }
                    usageTime += tmpContent.getUsageTimes();
                    contents.add(BeanUtil.toBean(tmpContent, ContentSimpleDTO.class));
                }
            }
            // 使用次数
            result.setUsageTimes(usageTime);
            // 附加内容
            result.setContents(contents);
            // 匹配标签
            List<LabelSimpleDTO> labels = ListUtil.list(false);
            // if (!result.getLabelIds().isEmpty()) {
            if (StringUtils.isNotBlank(result.getLabelIds())) {
                for (Long contentId : ContentHelper.splitLabelIds(result.getLabelIds())) {
                    CollectionLabel tmpLabel = labelMap.get(contentId);
                    if (null != tmpLabel) {
                        labels.add(BeanUtil.toBean(tmpLabel, LabelSimpleDTO.class));
                    }
                }
            }
            // 附加标签
            result.setLabels(labels);
            // 更新用户信息，用户真实姓名不要替换
            UserInfo tmpUser = userMap.get(result.getUserId());
            if (null != tmpUser) {
                result.setUserHeads(tmpUser.getUserHeads());
                result.setDepartmentName(tmpUser.getDepartmentName());
            }
            // 附加封面
            result.setCover(coverMap.get(result.getCover()));
        }

        return results;
    }

    /**
     * 列表转树
     *
     * @param lists  列表
     * @param rootId 根id
     * @return 树
     */
    private List<Tree<Long>> list2Tree(List<FolderOfCollection> lists, Long rootId) {
        if (CollUtil.isEmpty(lists)) {
            return ListUtil.empty();
        }

        // 补充序号
        for (FolderOfCollection list : lists) {
            list.setSerialNumber(lists.indexOf(list) + 1);
        }
        // 配置
        TreeNodeConfig treeNodeConfig = new TreeNodeConfig();
        // 自定义属性名
        treeNodeConfig.setWeightKey("serialNumber"); // 使用序号充当权重，排序根据权重升序
        treeNodeConfig.setIdKey("id");
        treeNodeConfig.setParentIdKey("parentId");
        // 最大递归深度，兼容根目录depth（-1）
        treeNodeConfig.setDeep(collectionConfiguration.getCollectionConfig().getMaxLevelForFolder() + 1);
        return TreeUtil.build(lists, rootId, treeNodeConfig, (treeNode, tree) -> {
            tree.setId(treeNode.getId());
            tree.setParentId(treeNode.getParentId());
            tree.setWeight(treeNode.getSerialNumber());
            tree.putExtra("type", treeNode.getType());
            tree.putExtra("name", treeNode.getName());
        });
    }

    /**
     * 修复收藏标签id
     */
    public void repairCollectionLabelIds() {
        // 标签关系表中读取所有推送的标签数据，根据标签id分组
        List<CollectionLabelRelation> labelRelationList = collectionLabelRelationService.getAll();
        Map<Long, Set<Long>> collectionAndLabels = MapUtil.newHashMap(true);
        labelRelationList.forEach(pushContentLabelRelation -> {
            if (collectionAndLabels.containsKey(pushContentLabelRelation.getCollectionId())) {
                collectionAndLabels.get(pushContentLabelRelation.getCollectionId()).add(pushContentLabelRelation.getLabelId());
            } else {
                Set<Long> labels = CollUtil.set(false);
                labels.add(pushContentLabelRelation.getLabelId());
                collectionAndLabels.put(pushContentLabelRelation.getCollectionId(), labels);
            }
        });
        if (CollUtil.isEmpty(collectionAndLabels)) {
            return;
        }
        // 逐个刷新标签数据
        collectionAndLabels.forEach((collectionId, labelList) -> {
            String labelIds = ContentHelper.processLabelIds(new ArrayList<>(labelList));
            collectionService.updateLabelIds(labelIds, collectionId);
        });
    }
}
