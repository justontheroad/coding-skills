package cn.qhdata.stxz.infrastructure.content.resource;

import cn.hutool.core.lang.tree.Tree;
import cn.qhdata.stxz.common.web.annotation.EnablePaging;
import cn.qhdata.stxz.common.api.permission.annotation.CheckHorizontal;
import cn.qhdata.stxz.common.api.permission.annotation.IdSource;
import cn.qhdata.stxz.common.api.permission.annotation.PreVerticalOverreach;
import cn.qhdata.stxz.common.api.permission.enums.PermissionCodeEnum;
import cn.qhdata.stxz.common.web.base.WebBaseResource;
import cn.qhdata.stxz.common.web.components.page.TableDataInfo;
import cn.qhdata.stxz.common.web.response.CommonResult;
import cn.qhdata.stxz.common.domain.enums.AlertLevelEnum;
import cn.qhdata.stxz.common.domain.enums.ModulesEnum;
import cn.qhdata.stxz.common.trace.annotation.ApiMonitor;
import cn.qhdata.stxz.common.trace.annotation.BusinessLog;
import cn.qhdata.stxz.common.trace.annotation.MonitorException;
import cn.qhdata.stxz.common.trace.annotation.ResponseThreshold;
import cn.qhdata.stxz.common.trace.enums.LogParameterTypeEnum;
import cn.qhdata.stxz.common.trace.enums.LogParserEnum;
import cn.qhdata.stxz.common.user.infrastructure.annotation.SecurelyAttachUserInfo;
import cn.qhdata.stxz.common.user.infrastructure.components.UserSecurity;
import cn.qhdata.stxz.common.web.utils.PageUtils;
import cn.qhdata.stxz.infrastructure.content.application.service.ICollectionAndContentApplicationService;
import cn.qhdata.stxz.infrastructure.content.application.service.IPushAndCollectionApplicationService;
import cn.qhdata.stxz.infrastructure.content.domain.collection.dto.*;
import cn.qhdata.stxz.infrastructure.content.domain.collection.entity.Collection;
import cn.qhdata.stxz.infrastructure.content.domain.collection.entity.CollectionLabel;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import javax.validation.constraints.NotEmpty;
import javax.validation.constraints.NotNull;
import java.util.Collections;
import java.util.List;
import java.util.Map;

/**
 * 收藏
 */
@RestController
//@PreVerticalOverreach(PermissionCodeEnum.INFRASTRUCTURE_CONTENT)
@RequestMapping("/api/collections")
public class CollectionsResource extends WebBaseResource {
    private final ICollectionAndContentApplicationService collectionAndContentApplicationService;

    private final IPushAndCollectionApplicationService pushAndCollectionApplicationService;

    CollectionsResource(ICollectionAndContentApplicationService collectionAndContentApplicationService, IPushAndCollectionApplicationService pushAndCollectionApplicationService) {
        this.collectionAndContentApplicationService = collectionAndContentApplicationService;
        this.pushAndCollectionApplicationService = pushAndCollectionApplicationService;
    }

    @SecurelyAttachUserInfo
    @MonitorException
    @GetMapping("/folder-tree")
    public CommonResult<List<Tree<Long>>> getFolderTree(@Validated CollectionQuery query) {
        return success(collectionAndContentApplicationService.getFolderTree(query));
    }

    @BusinessLog(
            module = ModulesEnum.OTHER,
            method = RequestMethod.POST,
            behavior = "add",
            parser = LogParserEnum.TEMPLATE,
            inParameterType = LogParameterTypeEnum.COMPLEX,
            template = "添加收藏文件夹，父亲id：%parentId%，文件夹名称：%name%，用户：%userRealName%。",
            interfaceMethod = "/api/collections/add-folder",
            inFieldNames = {"parentId", "name", "userRealName"},
            inParameterName = "dto"
    )
    @CheckHorizontal(
            idSource = @IdSource(idField = "dto.parentId"),
            entityClass = Collection.class,
            byEntityUserId = true,
            checkService = ICollectionAndContentApplicationService.class
    )
    @SecurelyAttachUserInfo
    @MonitorException
    @PostMapping("/add-folder")
    public CommonResult<Long> addFolder(@Validated @RequestBody FolderOfCollectionDTO dto) {
        return success(collectionAndContentApplicationService.addFolder(dto));
    }

    @BusinessLog(
            module = ModulesEnum.OTHER,
            method = RequestMethod.POST,
            behavior = "delete",
            parser = LogParserEnum.TEMPLATE,
            inParameterType = LogParameterTypeEnum.COMPLEX,
            template = "删除收藏/收藏文件夹，id：%id%，用户id：%userId%。",
            interfaceMethod = "/api/collections/delete",
            inFieldNames = {"id", "userId"},
            inParameterName = "dto"
    )
    @CheckHorizontal(
            idSource = @IdSource(idField = "dto.id"),
            entityClass = Collection.class,
            byEntityUserId = true,
            checkService = ICollectionAndContentApplicationService.class
    )
    @SecurelyAttachUserInfo
    @ApiMonitor(
            thresholds = {
                    @ResponseThreshold(severity = AlertLevelEnum.LOW, value = 0.1),
                    @ResponseThreshold(severity = AlertLevelEnum.HIGH, value = 0.2)
            }
    )
    @MonitorException
    @PostMapping("/delete")
    public CommonResult<Integer> delete(@Validated @RequestBody CommonRemoveForUserDTO dto) {
        return success(collectionAndContentApplicationService.delete(dto));
    }

    @BusinessLog(
            module = ModulesEnum.OTHER,
            method = RequestMethod.POST,
            behavior = "delete",
            parser = LogParserEnum.TEMPLATE,
            inParameterType = LogParameterTypeEnum.COMPLEX,
            template = "取消推送收藏，收藏id：%id%，用户id：%userId%。",
            interfaceMethod = "/api/collections/delete-from-push",
            inFieldNames = {"id", "userId"},
            inParameterName = "dto"
    )
    @SecurelyAttachUserInfo
    @MonitorException
    @PostMapping("/delete-from-push")
    public CommonResult<Integer> deleteFromPush(@Validated @RequestBody CommonRemoveForUserDTO dto) {
        return success(collectionAndContentApplicationService.deleteFromPush(dto));
    }

    @SecurelyAttachUserInfo
    @MonitorException
    @GetMapping("/labels")
    public CommonResult<List<CollectionLabel>> getCollectionLabel(@Validated CollectionLabelQuery query) {
        return success(collectionAndContentApplicationService.getCollectionLabel(query));
    }

    @SecurelyAttachUserInfo
    @PostMapping("/save-label")
    @MonitorException
    public CommonResult<Long> saveCollectionLabel(@Validated @RequestBody CollectionLabelDTO dto) {
        return success(collectionAndContentApplicationService.saveCollectionLabel(dto));
    }

    @SecurelyAttachUserInfo
    @MonitorException
    @GetMapping("/tree")
    public CommonResult<List<Tree<Long>>> getCollectionTree(@Validated CollectionUserQuery query) {
        return success(collectionAndContentApplicationService.getCollectionTree(query));
    }

    @SecurelyAttachUserInfo
    @ApiMonitor(
            thresholds = {
                    @ResponseThreshold(severity = AlertLevelEnum.LOW, value = 0.1),
                    @ResponseThreshold(severity = AlertLevelEnum.HIGH, value = 0.2)
            }
    )
    @MonitorException
    @GetMapping("/condition-for-children")
    public CommonResult<Map<String, Object>> conditionForChildren(@Validated CollectionUserQuery query) {
        return success(collectionAndContentApplicationService.conditionForCollectionChildren(query));
    }

    @CheckHorizontal(
            idSource = @IdSource(idField = "query.parentId"),
            entityClass = Collection.class,
            byEntityUserId = true,
            checkService = ICollectionAndContentApplicationService.class
    )
    @SecurelyAttachUserInfo
//    @EnablePaging // 注解执行顺序问题，先于@RequestBody执行，导致获取不到分页参数
    @PostMapping("/children")
    @ApiMonitor(
            thresholds = {
                    @ResponseThreshold(severity = AlertLevelEnum.LOW, value = 0.1),
                    @ResponseThreshold(severity = AlertLevelEnum.HIGH, value = 0.2)
            }
    )
    @MonitorException
    public CommonResult<TableDataInfo> children(@Validated @RequestBody CollectionUserQuery query) {
        PageUtils.startPage(query.getPageNum(), query.getPageSize(), query.getCount());
        return success(pushAndCollectionApplicationService.getCollectionChildren(query));
        // return success(collectionAndContentApplicationService.getCollectionChildren(query));
    }

    @SecurelyAttachUserInfo
    @MonitorException
    @GetMapping("/has-children/{parentId}")
    public CommonResult<Boolean> hasChildren(@Validated CollectionUserQuery query) {
        return success(collectionAndContentApplicationService.hasChildren(query));
    }

    @BusinessLog(
            module = ModulesEnum.OTHER,
            method = RequestMethod.POST,
            behavior = "update",
            parser = LogParserEnum.TEMPLATE,
            inParameterType = LogParameterTypeEnum.COMPLEX,
            template = "修改收藏文件夹名称，收藏文件夹id：%id%，名称：%name%，用户id：%userId%。",
            interfaceMethod = "/api/collections/modify-name",
            inFieldNames = {"id", "name", "userId"},
            inParameterName = "dto"
    )
    @CheckHorizontal(
            idSource = @IdSource(idField = "dto.id"),
            entityClass = Collection.class,
            byEntityUserId = true,
            checkService = ICollectionAndContentApplicationService.class
    )
    @SecurelyAttachUserInfo
    @MonitorException
    @PostMapping("/modify-name")
    public CommonResult<Integer> modifyName(@Validated @RequestBody CollectionNameEditDTO dto) {
        return success(collectionAndContentApplicationService.modifyCollectionName(dto));
    }

    @Deprecated
    @SecurelyAttachUserInfo
    @PostMapping("/move")
    public CommonResult<Integer> moveCollection(@Validated @RequestBody CollectionMoveDTO dto) {
        return success(collectionAndContentApplicationService.moveCollection(dto));
    }

    @Deprecated
    @SecurelyAttachUserInfo
    @PostMapping("/move-folder")
    public CommonResult<Integer> moveFolder(@Validated @RequestBody CollectionMoveDTO dto) {
        return success(collectionAndContentApplicationService.moveFolder(dto));
    }

    @BusinessLog(
            module = ModulesEnum.OTHER,
            method = RequestMethod.POST,
            behavior = "update",
            parser = LogParserEnum.TEMPLATE,
            inParameterType = LogParameterTypeEnum.COMPLEX,
            template = "移动收藏文件夹，收藏文件夹id：%id%，目标文件夹id：%targetNodeId%，移动类型：%type%，父亲id：%parentId%，用户id：%userId%。",
            interfaceMethod = "/api/collections/move-folder-v2",
            inFieldNames = {"id", "targetNodeId", "type", "parentId", "userId"},
            inParameterName = "dto"
    )
    @CheckHorizontal(
            idSource = @IdSource(idField = "dto.id"),
            entityClass = Collection.class,
            byEntityUserId = true,
            checkService = ICollectionAndContentApplicationService.class
    )
    @SecurelyAttachUserInfo
    @MonitorException
    @PostMapping("/move-folder-v2")
    public CommonResult<Integer> moveFolder(@Validated @RequestBody CollectionMoveV2DTO dto) {
        return success(collectionAndContentApplicationService.moveFolder(dto));
    }

    @BusinessLog(
            module = ModulesEnum.OTHER,
            method = RequestMethod.POST,
            behavior = "update",
            parser = LogParserEnum.TEMPLATE,
            inParameterType = LogParameterTypeEnum.COMPLEX,
            template = "收藏移动到文件夹，id：%id%，文件夹id：%parentId%，用户id：%userId%。",
            interfaceMethod = "/api/collections/move-to-folder",
            inFieldNames = {"id", "parentId", "userId"},
            inParameterName = "dto"
    )
    @CheckHorizontal(
            idSource = @IdSource(idField = "dto.id"),
            entityClass = Collection.class,
            byEntityUserId = true,
            checkService = ICollectionAndContentApplicationService.class
    )
    @SecurelyAttachUserInfo
    @MonitorException
    @PostMapping("/move-to-folder")
    public CommonResult<Integer> moveToFolder(@Validated @RequestBody CollectionMoveDTO dto) {
        return success(collectionAndContentApplicationService.collectionMoveToFolder(dto));
    }

    @SecurelyAttachUserInfo
    @EnablePaging
    @MonitorException
    @GetMapping("/search")
    public CommonResult<TableDataInfo> searchCollections(@Validated CollectionUserQuery query) {
        return success(pushAndCollectionApplicationService.searchCollections(query));
        // return success(collectionAndContentApplicationService.searchCollectionsWithPaging(query));
    }

    @SecurelyAttachUserInfo
    @EnablePaging
    @MonitorException
    @GetMapping("/mark-creation/search")
    public CommonResult<TableDataInfo> searchCollectionsWithMarkCreation(@Validated CollectionUserQuery query) {
        return success(pushAndCollectionApplicationService.searchCollectionsWithMarkCreation(query));
    }

    @BusinessLog(
            module = ModulesEnum.OTHER,
            method = RequestMethod.POST,
            behavior = "add",
            parser = LogParserEnum.TEMPLATE,
            inParameterType = LogParameterTypeEnum.COMPLEX,
            template = "添加收藏，模块：%module%，名称：%name%，标签/类型id：%labelIds%，关联业务id：%relationId%，来源：%source%，附加信息：%extra%，用户：%userRealName%。",
            interfaceMethod = "/api/collections/add",
            inFieldNames = {"module", "name", "labelIds", "relationId", "source", "extra", "userRealName"},
            inParameterName = "dto"
    )
    @CheckHorizontal(
            idSource = @IdSource(idField = "dto.parentId"),
            entityClass = Collection.class,
            byEntityUserId = true,
            checkService = ICollectionAndContentApplicationService.class
    )
    @SecurelyAttachUserInfo
    @MonitorException
    @PostMapping("/add")
    public CommonResult<Long> saveCollection(@Validated @RequestBody CollectionEditDTO dto) {
        return success(collectionAndContentApplicationService.addCollection(dto));
    }

    @GetMapping("/push-contents-has-been-collection/{pushContentIds}")
    @MonitorException
    public CommonResult<?> pushContentsHasBeenCollection(@PathVariable @NotEmpty List<Long> pushContentIds) {
        Long userId = UserSecurity.securelyGetUserId();
        return success(collectionAndContentApplicationService.pushContentsHasBeenCollection(pushContentIds, userId));
    }

    @GetMapping("/push-contents-has-been-collection/status/{pushContentId}")
    @MonitorException
    public CommonResult<?> pushContentsHasBeenCollection(@PathVariable @NotNull Long pushContentId) {
        Long userId = UserSecurity.securelyGetUserId();
        Map<Long, Boolean> results = collectionAndContentApplicationService.pushContentsHasBeenCollection(Collections.singletonList(pushContentId), userId);
        return success(results.getOrDefault(pushContentId, false));
    }

    @BusinessLog(
            module = ModulesEnum.OTHER,
            method = RequestMethod.POST,
            behavior = "add",
            parser = LogParserEnum.TEMPLATE,
            inParameterType = LogParameterTypeEnum.COMPLEX,
            template = "收藏推送，推送id：%pushContentId%，收藏名称：%name%，标签id：%labelIds%，用户：%userRealName%。",
            interfaceMethod = "/api/collections/add-from-push",
            inFieldNames = {"pushContentId", "name", "labelIds", "userRealName"},
            inParameterName = "dto"
    )
    @SecurelyAttachUserInfo
    @ApiMonitor(
            thresholds = {
                    @ResponseThreshold(severity = AlertLevelEnum.LOW, value = 0.1),
                    @ResponseThreshold(severity = AlertLevelEnum.HIGH, value = 0.2)
            }
    )
    @CheckHorizontal(
            idSource = @IdSource(idField = "dto.parentId"),
            entityClass = Collection.class,
            byEntityUserId = true,
            checkService = ICollectionAndContentApplicationService.class
    )
    @MonitorException
    @PostMapping("/add-from-push")
    public CommonResult<Long> saveCollectionFromPush(@Validated @RequestBody CollectionFromPushDTO dto) {
        return success(collectionAndContentApplicationService.addCollectionFromPush(dto));
    }

    @SecurelyAttachUserInfo
    @MonitorException
    @GetMapping("/get-used-folder")
    public CommonResult<Long> getUsedFolder(CollectionUserQuery query) {
        return success(collectionAndContentApplicationService.getUsedFolder(query.getUserId()));
    }

    /**
     * 修复收藏标签
     */
    @GetMapping("/repair-collection-label")
    public CommonResult<?> repairPushContentLabelIds() {
        UserSecurity.userMustLogin();
        collectionAndContentApplicationService.repairCollectionLabelIds();
        return success();
    }
}
